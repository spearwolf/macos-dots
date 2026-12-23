// Regenbogen-Rahmen fuer das fokussierte Ghostty-Surface.
//
// Ein konischer Farbverlauf dreht sich langsam um die Fenstermitte, lokal per
// Noise verbogen, und jede Stelle atmet in eigener Phase. Die
// Leuchtkraft ist nicht homogen: grossflaechiges Rauschen (fbm) wandert
// langsam ueber das Fenster und dunkelt den Rand stellenweise deutlich ab.
// Vom Rand steigen Flammen nach innen auf (hoechstens FLAME_PX), ruhig genug,
// damit nichts zappelt. Gezeichnet wird nur, solange das
// Surface den Fokus hat (iFocus); unfokussierte Fenster und Splits bleiben
// unveraendert. Ghostty laesst die Animationsschleife ohnehin nur im
// fokussierten Surface laufen (custom-shader-animation = true).
//
// Alle Masse in Pixeln, auf Retina also 2 px = 1 pt.

const float BORDER_PX = 3.0;   // Rahmenbreite
const float RADIUS_TOP_PX    = 0.0;  // Ecken oben: eckig, darueber liegt die Tab-Leiste
const float RADIUS_BOTTOM_PX = 38.0; // Ecken unten: Fensterecke von macOS 27 (~36 px gemessen)
const float TOP_DIM   = 0.03;  // Restanteil oben, damit Ghosttys blauer Fortschrittsbalken
                               // (OSC 9;4, Farbe nicht konfigurierbar) vorne bleibt
const float TOP_FADE_PX = 960.0; // Uebergangszone zur gedimmten Oberkante
                                 // (hoechstens die halbe Surface-Hoehe, s. mainImage)
const float GLOW_PX   = 10.0;  // Reichweite des inneren Leuchtens
const float SPIN_SEC  = 6.0;   // Dauer einer vollen Farbumdrehung
const float PULSE_SEC = 2.4;   // Dauer eines Atemzugs
const float FADE_SEC  = 0.35;  // Einblenden nach Fokusgewinn
const float PASTEL    = 0.35;  // Anteil Weiss, damit es zu Dracula passt

// Farbe und Atmen nicht im Gleichtakt: ein eigenes Noise-Feld verbiegt den
// Farbton lokal und gibt jeder Stelle eine eigene Puls-Phase.
const float HUE_SCALE_PX = 500.0; // Groesse der Farbinseln
const float HUE_DRIFT    = 0.03;  // Wandergeschwindigkeit (Rauschzellen pro s)
const float HUE_WARP     = 0.6;   // lokale Farbtonverschiebung (Anteil des Farbkreises)
const float PULSE_PHASE  = 1.5;   // Phasenversatz des Pulsierens (Umdrehungen)

// Leuchtkraft-Rauschen: Deckkraft des Rands zwischen LUMA_MIN und LUMA_MAX.
const float LUMA_MIN      = 0.12;  // dunkelste Stellen
const float LUMA_MAX      = 0.72;  // hellste Stellen (vorher fest 0.65)
const float LUMA_SCALE_PX = 350.0; // Groesse der hellen/dunklen Flecken
const float LUMA_DRIFT    = 0.04;  // Wandergeschwindigkeit (Rauschzellen pro s)

// Flammen nach innen: Rauschen in Randkoordinaten (entlang / nach innen),
// das mit FLAME_RISE_PX nach innen aufsteigt.
const float FLAME_PX        = 32.0; // maximale Hoehe grosser Flammen (32 px = 16 pt)
const float FLAME_MIN_PX    = 3.0;  // Saum ueberall sonst
const float FLAME_GAP       = 4.0;  // Abstand grosser Flammen (in Zungenbreiten)
const float FLAME_SPARSE    = 0.62; // Schwelle 0..1: hoeher = seltener grosse Flammen
const float FLAME_LIFE      = 0.2;  // wie schnell grosse Flammen kommen und gehen (1/s)
// Gegen Stillstand: die Flammenfelder wandern entlang des Rands. Die feinen
// Zungen fahren mit ihrem Feld mit und bewegen sich darin nur relativ dazu.
const float FLAME_DRIFT_PX  = 24.0; // Flammenfelder wandern (px/s)
const float FLAME_WANDER_PX = 12.0; // Zungen relativ zu ihrem Feld (px/s, gegenlaeufig)
const float FLAME_SWAY_PX   = 10.0; // Pendeln der Zungen wie im Wind (Amplitude px)
const float FLAME_SWAY_SEC  = 14.0; // Dauer einer Pendelbewegung
const float FLAME_SCALE_PX  = 14.0; // Breite einer Flammenzunge entlang des Rands
const float FLAME_DETAIL_PX = 10.0; // Koernung nach innen
const float FLAME_RISE_PX   = 10.0; // Aufstiegsgeschwindigkeit nach innen (px/s)
const float FLAME_ALPHA     = 0.85; // Deckkraft der Flammen relativ zum Rand

const float TAU = 6.2831853;

vec3 hue(float h) {
    return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

// Value Noise mit weicher Interpolation, Wertebereich 0..1.
float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float n00 = hash(i);
    float n10 = hash(i + vec2(1.0, 0.0));
    float n01 = hash(i + vec2(0.0, 1.0));
    float n11 = hash(i + vec2(1.0, 1.0));
    return mix(mix(n00, n10, u.x), mix(n01, n11, u.x), u.y);
}

float hash3(vec3 p) {
    p = fract(p * 0.3183099 + 0.1);
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise3(vec3 x) {
    vec3 i = floor(x);
    vec3 f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash3(i + vec3(0.0, 0.0, 0.0)), hash3(i + vec3(1.0, 0.0, 0.0)), f.x),
                   mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
               mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x),
                   mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

float fbm3(vec3 p) {
    float v = 0.0;
    float amp = 0.5;
    for (int i = 0; i < 3; i++) {
        v += amp * vnoise3(p);
        p = p * 2.03 + 17.0;
        amp *= 0.5;
    }
    return v / 0.875;
}

// Drei Oktaven, normiert auf 0..1.
float fbm(vec2 p) {
    float v = 0.0;
    float amp = 0.5;
    for (int i = 0; i < 3; i++) {
        v += amp * vnoise(p);
        p = p * 2.03 + 17.0;
        amp *= 0.5;
    }
    return v / 0.875;
}

// Signierter Abstand zu einem abgerundeten Rechteck (negativ = innen),
// Radius oben und unten getrennt (p.y > 0 = obere Haelfte, s. mainImage).
float sdRoundBox(vec2 p, vec2 b) {
    float r = p.y > 0.0 ? RADIUS_TOP_PX : RADIUS_BOTTOM_PX;
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 term = texture(iChannel0, fragCoord / iResolution.xy);
    fragColor = term;
    if (iFocus == 0) return;

    vec2 hs = iResolution.xy * 0.5;
    vec2 p = fragCoord - hs;
    p.y = -p.y;  // Ghostty: fragCoord.y waechst nach unten (anders als Shadertoy)
    float d = -sdRoundBox(p, hs);             // Abstand nach innen ab Rand
    if (d < 0.0) return;                      // ausserhalb der runden Ecke
    if (d > BORDER_PX + FLAME_PX + 4.0 * GLOW_PX) return;  // Innenflaeche: nichts zu tun

    float t     = iTime;
    float fade  = clamp((iTime - iTimeFocus) / FADE_SEC, 0.0, 1.0);
    float hn    = fbm(fragCoord / HUE_SCALE_PX + vec2(-0.6, 0.8) * t * HUE_DRIFT);
    float pulse = 0.5 + 0.5 * sin(t * TAU / PULSE_SEC + hn * TAU * PULSE_PHASE);
    float ang   = atan(p.y, p.x) / TAU;
    vec3  col   = mix(hue(ang + t / SPIN_SEC + (hn - 0.5) * HUE_WARP), vec3(1.0), PASTEL);

    // Kappung auf die halbe Hoehe: in kleinen Fenstern/Splits bleibt die Unterkante hell.
    float topFade = min(TOP_FADE_PX, hs.y);
    float top  = mix(1.0, TOP_DIM, smoothstep(hs.y - topFade, hs.y - BORDER_PX, p.y));
    fade *= top;

    // Grossflaechige Leuchtkraft: helle und dunkle Flecken wandern langsam.
    float n    = smoothstep(0.2, 0.8,
                 fbm(fragCoord / LUMA_SCALE_PX + vec2(1.0, -0.7) * t * LUMA_DRIFT));
    float luma = mix(LUMA_MIN, LUMA_MAX, n) * (0.9 + 0.1 * pulse);

    // Flammen: "entlang des Rands" laeuft als Kreis durch 3D-Noise (keine Naht
    // beim Winkelsprung), "nach innen" scrollt mit der Zeit -> Zungen steigen auf.
    // Beide Felder wandern entlang des Rands (Winkelversatz), sonst stehen die
    // Zungen fest an ihrem Platz. Das Pendeln hat eine ortsabhaengige Phase
    // (ganzzahliges Vielfaches von ang, damit es am Winkelsprung stetig bleibt).
    float perim = (iResolution.x + iResolution.y) * 2.0;
    float ringR = perim / (TAU * FLAME_SCALE_PX);
    float sway  = FLAME_SWAY_PX * sin(t * TAU / FLAME_SWAY_SEC + ang * TAU * 3.0);
    float angF  = (ang + (t * (FLAME_WANDER_PX - FLAME_DRIFT_PX) + sway) / perim) * TAU;
    float angE  = (ang - t * FLAME_DRIFT_PX / perim) * TAU;
    vec2  ring  = vec2(cos(angF), sin(angF)) * ringR;
    vec2  ringE = vec2(cos(angE), sin(angE)) * ringR;
    float fd    = max(d - (BORDER_PX - 1.0), 0.0);  // ab Innenkante des Rands
    float fn    = fbm3(vec3(ring, (fd - t * FLAME_RISE_PX) / FLAME_DETAIL_PX));
    // Grosse Flammen nur vereinzelt: grobes Rauschen entlang des Rands als Huelle.
    float env   = smoothstep(FLAME_SPARSE, FLAME_SPARSE + 0.2,
                  vnoise3(vec3(ringE / FLAME_GAP, t * FLAME_LIFE)));
    float hmax  = mix(FLAME_MIN_PX, FLAME_PX, env) * (0.6 + 0.4 * n);
    float flame = smoothstep(0.0, 0.3, fn - fd / hmax)
                * (1.0 - 0.7 * smoothstep(0.0, hmax, fd))  // Spitzen weich auslaufend
                * FLAME_ALPHA;

    float edge = 1.0 - smoothstep(BORDER_PX - 1.0, BORDER_PX, d);
    float a    = max(edge, flame) * luma * fade;
    float glow = exp(-d / (GLOW_PX * (0.6 + 0.4 * pulse)))
               * (0.04 + 0.06 * pulse) * mix(0.3, 1.0, n) * (1.0 - edge) * fade;

    fragColor = vec4(mix(term.rgb, col, a) + col * glow,
                     max(term.a, max(a, glow)));
}
