// Cyber-Ops Theme — Red Pulse Shader (0.35s Kinetic Tremor & Crimson Split)
float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec2 px = 1.0 / iResolution.xy;

    float tick = floor(iTime * 58.0);
    float shakeX = (hash11(tick) - 0.5) * 3.8 * px.x;
    float shakeY = (hash11(tick + 19.7) - 0.5) * 1.6 * px.y;

    float bandSeed = floor(uv.y * 28.0) + tick * 1.3;
    float bandHit = step(0.91, hash11(bandSeed));
    float sliceShift = bandHit * (hash11(bandSeed + 7.1) - 0.5) * 12.0 * px.x;

    vec2 baseUV = clamp(uv + vec2(shakeX + sliceShift, shakeY), vec2(0.001), vec2(0.999));
    vec2 rgbShift = vec2((2.5 + bandHit * 2.5) * px.x, 0.0);

    vec4 cMid = texture(iChannel0, baseUV);
    float r = texture(iChannel0, clamp(baseUV + rgbShift, vec2(0.001), vec2(0.999))).r;
    float b = texture(iChannel0, clamp(baseUV - rgbShift, vec2(0.001), vec2(0.999))).b;
    vec3 col = vec3(r, cMid.g, b);

    float scan = sin(fragCoord.y * 1.6 + iTime * 90.0) * 0.035;
    col += vec3(1.0, 0.0, 0.18) * max(scan, 0.0);

    vec2 borderDist = min(uv, 1.0 - uv);
    float edgeDist = min(borderDist.x * iResolution.x, borderDist.y * iResolution.y);
    float borderPulse = smoothstep(14.0, 0.0, edgeDist) * (0.48 + 0.25 * sin(iTime * 48.0));
    col = mix(col, vec3(1.0, 0.0, 0.235), borderPulse * 0.58);

    fragColor = vec4(col, max(cMid.a, borderPulse * 0.68));
}
