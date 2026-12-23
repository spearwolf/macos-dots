// Experiment: RGB-Glitch an vereinzelten Stellen des Terminal-Inhalts.
//
// Eine Maske aus 3D-Noise (x, y, Zeit) waehlt einen kleinen Teil der Flaeche
// aus; Flecken tauchen auf, wandern ein wenig und vergehen wieder. Das
// Zwei Modi (SPLIT): klassische Kanaltrennung -- Rot und Blau wandern in
// entgegengesetzte Richtungen, Gruen bleibt; der Text selbst zerfaellt in seine
// Farbanteile. Oder Saeume -- das Bild bleibt stehen, Rot- und Blau-Geist
// legen sich per max() darueber, weisser Text bleibt weiss.
// Die Verschiebung kommt aus feinkoernigem Noise, betont horizontal wie bei
// einem Videoglitch. Laeuft vor rainbow-border.glsl, damit der Rahmen ruhig
// bleibt. Unfokussiert: kein Effekt.
//
// Alle Masse in Pixeln, auf Retina also 2 px = 1 pt.

const float AMP_PX    = 10.0;  // maximale Verschiebung der Farbkanaele im Fleck (Noise erreicht davon meist 30-60 %)
const float AMP_Y     = 0.3;   // vertikaler Anteil (1 = gleich stark wie horizontal)
const float GHOST     = 0.9;   // Staerke der Farbgeister (nur Saum-Modus)
const bool  SPLIT     = true;  // true = Kanaltrennung, false = Saeume
const float WARP_PX   = 70.0;  // Zellgroesse des Verschiebungsfelds (klein = unruhiger)
const float WARP_SPEED = 0.35; // wie schnell sich das Feld veraendert (1/s)
const float FADE_SEC  = 0.6;   // Einblenden nach Fokusgewinn

// Maske: wo und wann es glitcht.
const float MASK_PX   = 300.0; // Groesse der Flecken
const float MASK_LIFE = 0.08;  // wie schnell Flecken kommen und gehen (1/s)
const float MASK_DRIFT = 0.02; // langsames Wandern (Zellen pro s)
const float MASK_ON   = 0.72;  // Schwelle 0..1: hoeher = kleinerer Anteil
const float MASK_SOFT = 0.05;  // weicher Uebergang an den Fleckraendern

// Debug: betroffene Bereiche einfaerben (Staerke = Maske). Fuer den Alltag false.
const bool  DEBUG_MASK  = false;
const vec3  DEBUG_COLOR = vec3(0.2, 1.0, 0.4);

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

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 res = iResolution.xy;
    fragColor = texture(iChannel0, fragCoord / res);
    if (iFocus == 0) return;

    float fade = clamp((iTime - iTimeFocus) / FADE_SEC, 0.0, 1.0);
    vec3  mq   = vec3(fragCoord / MASK_PX + vec2(1.0, 0.6) * iTime * MASK_DRIFT,
                      iTime * MASK_LIFE);
    float mn   = 0.7 * vnoise3(mq) + 0.3 * vnoise3(mq * 2.3 + 11.0);  // 2 Oktaven: rundere Flecken
    float mask = smoothstep(MASK_ON, MASK_ON + MASK_SOFT, mn) * fade;
    if (mask <= 0.0) return;  // der Grossteil der Flaeche: unveraendert

    // Verschiebung aus zwei unabhaengigen Noise-Feldern: Nachbarbereiche im
    // Fleck glitchen unterschiedlich statt gemeinsam.
    vec3 wq  = vec3(fragCoord / WARP_PX, iTime * WARP_SPEED);
    vec2 off = vec2(vnoise3(wq), vnoise3(wq + vec3(31.7, 17.3, 5.1))) * 2.0 - 1.0;
    off *= AMP_PX * mask * vec2(1.0, AMP_Y);

    vec4 rs = texture(iChannel0, (fragCoord + off) / res);
    vec4 bs = texture(iChannel0, (fragCoord - off) / res);
    if (SPLIT) {
        // Kanaltrennung: Rot und Blau ersetzt, Gruen bleibt an Ort und Stelle.
        fragColor.r = rs.r;
        fragColor.b = bs.b;
        fragColor.a = max(fragColor.a, max(rs.a, bs.a));
    } else {
        // Saeume: Original bleibt, Rot- und Blau-Geist kommen per max() dazu.
        fragColor.r = max(fragColor.r, mix(fragColor.r, rs.r, GHOST));
        fragColor.b = max(fragColor.b, mix(fragColor.b, bs.b, GHOST));
    }
    if (DEBUG_MASK) fragColor.rgb = mix(fragColor.rgb, DEBUG_COLOR, 0.35 * mask);
}
