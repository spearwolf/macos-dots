// Regenbogen-Rahmen fuer das fokussierte Ghostty-Surface.
//
// Ein konischer Farbverlauf dreht sich langsam um die Fenstermitte, Rahmen und
// inneres Leuchten "atmen" dazu. Gezeichnet wird nur, solange das Surface den
// Fokus hat (iFocus); unfokussierte Fenster und Splits bleiben unveraendert.
// Ghostty laesst die Animationsschleife ohnehin nur im fokussierten Surface
// laufen (custom-shader-animation = true).
//
// Alle Masse in Pixeln, auf Retina also 2 px = 1 pt.

const float BORDER_PX = 3.0;   // Rahmenbreite
const float RADIUS_TOP_PX    = 20.0; // Ecken oben: Surface beginnt unter der Tab-Leiste
const float RADIUS_BOTTOM_PX = 38.0; // Ecken unten: Fensterecke von macOS 27 (~36 px gemessen)
const float TOP_DIM   = 0.15;  // Restanteil oben, damit Ghosttys blauer Fortschrittsbalken
                               // (OSC 9;4, Farbe nicht konfigurierbar) vorne bleibt
const float TOP_FADE_PX = 80.0; // Uebergangszone zur gedimmten Oberkante
const float GLOW_PX   = 10.0;  // Reichweite des inneren Leuchtens
const float SPIN_SEC  = 6.0;   // Dauer einer vollen Farbumdrehung
const float PULSE_SEC = 2.4;   // Dauer eines Atemzugs
const float FADE_SEC  = 0.35;  // Einblenden nach Fokusgewinn
const float PASTEL    = 0.35;  // Anteil Weiss, damit es zu Dracula passt

const float TAU = 6.2831853;

vec3 hue(float h) {
    return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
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

    float fade  = clamp((iTime - iTimeFocus) / FADE_SEC, 0.0, 1.0);
    float pulse = 0.5 + 0.5 * sin(iTime * TAU / PULSE_SEC);
    float ang   = atan(p.y, p.x) / TAU;
    vec3  col   = mix(hue(ang + iTime / SPIN_SEC), vec3(1.0), PASTEL);

    float top  = mix(1.0, TOP_DIM, smoothstep(hs.y - TOP_FADE_PX, hs.y - BORDER_PX, p.y));
    fade *= top;

    float edge = 1.0 - smoothstep(BORDER_PX - 1.0, BORDER_PX, d);
    float a    = edge * (0.45 + 0.2 * pulse) * fade;
    float glow = exp(-d / (GLOW_PX * (0.6 + 0.4 * pulse)))
               * (0.04 + 0.06 * pulse) * (1.0 - edge) * fade;

    fragColor = vec4(mix(term.rgb, col, a) + col * glow,
                     max(term.a, max(a, glow)));
}
