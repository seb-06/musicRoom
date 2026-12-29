vec3 snowy(vec2 at) {
    float beat = floor(time * 24.0), row = floor(at.y * 116.0);
    float x = floor(at.x * 150.0 + 3.0 * hash(vec2(row, beat)));
    float n = hash(vec2(x, row) + vec2(beat * 7.13, beat * 3.71));
    n = 0.10 + 0.34 * step(0.36, n) + 0.42 * step(0.76, n);
    n *= 0.86 + 0.14 * sin(at.y * 8.0 - time * 1.9);
    float tear = step(0.985, hash(vec2(row, beat * 1.7)));
    return ambient(clamp(n + 0.25 * tear, 0.0, 1.0));
}

vec3 tube(vec2 p, vec3 col) {
    vec2 t = on(SCREEN, p), c = t - 0.5;
    vec2 q = abs(c) * SCREEN_SIZE - SCREEN_SIZE * 0.5 + 2.8;
    float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 2.8, px = fwidth(edge);
    if (edge > px)
        return col;
    vec2 at = c * (1.0 + BULGE * dot(c, c)) / (1.0 + BULGE * 0.25) + 0.5;
    vec4 s = texture(screen, clamp(at, 0.0, 1.0));
    float split = texture(screen, clamp(at + vec2(0.0016, 0.0), 0.0, 1.0)).r;
    vec3 c3 = s.a > 0.996 ? vec3(split, s.gb) : s.rgb + snowy(at) * (1.0 - s.a);
    c3 = mix(ambient(0.05), vec3(1.0), c3 * 0.97);
    float line = at.y * 116.0, fine = 1.0 - smoothstep(0.28, 0.50, fwidth(line));
    c3 *= 1.0 - fine * 0.15 * (0.5 + 0.5 * cos(line * 6.2831853));
    c3 *= 1.0 - 0.42 * smoothstep(-4.2, 0.0, edge);
    c3 *= 1.0 + 0.012 * sin(time * 9.0);
    float slant = at.x + at.y * 0.42;
    float shine = smoothstep(0.148, 0.152, slant) * (1.0 - smoothstep(0.298, 0.302, slant)) + smoothstep(0.330, 0.334, slant) * (1.0 - smoothstep(0.372, 0.376, slant));
    c3 = mix(c3, ambient(0.95), shine * 0.085 * (1.0 - smoothstep(0.30, 0.74, at.y)));
    return mix(col, c3, 1.0 - smoothstep(-px, px, edge));
}

vec3 spill(vec2 p, vec3 col) {
    vec2 mid = SCREEN_BOX.xy + SCREEN_BOX.zw * 0.5, o = abs(p - mid) - SCREEN_BOX.zw * 0.5;
    float off = length(max(o, 0.0));
    if (off > 260.0)
        return col;
    vec4 mean = textureLod(screen, vec2(0.5, 0.42), 9.0);
    vec3 light = mean.rgb + ambient(0.62) * (1.0 - mean.a);
    float table = exp(-length((p - vec2(mid.x, 985.0)) / vec2(330.0, 62.0)) * 1.6) * smoothstep(925.0, 960.0, p.y);
    return col + light * (col * 0.9 + 0.05) * (0.60 * exp(-off / 26.0) + 1.6 * table);
}
