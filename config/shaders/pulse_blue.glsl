// Cyber-Ops Theme — Blue Pulse Shader (0.35s Telemetry Vibration & Cyan Sweep)
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec2 px = 1.0 / iResolution.xy;

    float wave = sin(uv.y * 42.0 + iTime * 75.0);
    vec2 baseUV = clamp(uv + vec2(wave * 1.35 * px.x, 0.0), vec2(0.001), vec2(0.999));

    vec2 shift = vec2(1.9 * px.x, 0.0);
    vec4 cMid = texture(iChannel0, baseUV);
    float r = texture(iChannel0, clamp(baseUV - shift, vec2(0.001), vec2(0.999))).r;
    float g = texture(iChannel0, clamp(baseUV + shift * 0.5, vec2(0.001), vec2(0.999))).g;
    float b = texture(iChannel0, clamp(baseUV + shift, vec2(0.001), vec2(0.999))).b;
    vec3 col = vec3(r, g, b);

    float sweepY = fract(iTime * 2.8);
    float scanBar = smoothstep(0.045, 0.0, abs(uv.y - sweepY)) * 0.18;
    vec3 cyanNeon = vec3(0.000, 0.898, 1.000);
    col += cyanNeon * scanBar;

    vec2 borderDist = min(uv, 1.0 - uv);
    float edgeDist = min(borderDist.x * iResolution.x, borderDist.y * iResolution.y);
    float borderGlow = smoothstep(12.0, 0.0, edgeDist) * 0.50;
    col = mix(col, cyanNeon, borderGlow);

    fragColor = vec4(col, max(cMid.a, max(borderGlow * 0.65, scanBar)));
}
