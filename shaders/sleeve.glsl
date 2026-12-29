vec3 cardboard(vec3 ink, vec2 uv, float seed) {
    vec2 at = uv * 100.0 + seed * 37.0;
    vec2 slant = mat2(0.8, 0.6, -0.6, 0.8) * at;
    float fine = noise(at * 4.7) * 0.6 + noise(slant * 2.3 + 40.0) * 0.4;
    float soft = noise(at * 0.09) * 0.6 + noise(at * 0.27 + 9.0) * 0.4;
    float speck = smoothstep(0.36, 0.66, fine * 0.62 + noise(slant * 0.93 + 17.0) * 0.38);
    vec3 card = mix(ambient(0.90), glow(0.92), 0.45) * (0.88 + 0.14 * fine);

    float l = dot(ink, vec3(0.299, 0.587, 0.114));
    vec3 c = mix(vec3(l), ink, 0.90) * mix(vec3(1.0), card, 0.46);
    c = c * 0.93 + card * 0.05;
    c *= (0.94 + 0.12 * fine) * (0.95 + 0.10 * soft);

    vec2 m = uv - 0.5;
    float r = length(m);
    float patchy = 0.18 + 0.82 * smoothstep(0.28, 0.72, noise(m / max(r, 0.001) * 1.9 + seed * 5.0));
    float press = smoothstep(0.476, 0.471, r) * exp(-max(0.471 - r, 0.0) / 0.017);
    float hub = smoothstep(0.171, 0.166, r) * exp(-max(0.166 - r, 0.0) / 0.013);
    c *= 1.0 + wear * 0.13 * patchy * (exp(-pow((r - 0.470) / 0.003, 2.0)) - exp(-pow((r - 0.478) / 0.003, 2.0)));
    c = mix(c, card, wear * 0.62 * (press + 0.45 * hub) * patchy * speck);

    vec2 q = min(uv, 1.0 - uv);
    float rough = noise(at * 0.5 + 3.0) * 0.6 + noise(at * 1.6 + 8.0) * 0.4;
    float rim = smoothstep(0.003 + 0.010 * rough * rough, 0.001, min(q.x, q.y));
    float tip = smoothstep(0.046, 0.010, length(q) + 0.020 * rough);
    c = mix(c, card, min(0.86, wear * 1.35 * max(0.75 * rim, tip)) * (0.45 + 0.55 * speck));

    float rub = smoothstep(0.52, 0.80, noise(slant * 0.045 + seed * 3.0));
    c = mix(c, card, wear * 0.07 * rub * speck);

    vec2 end = vec2(step(0.5, fract(seed * 0.618)), step(0.5, fract(seed * 0.382 + 0.1)));
    vec2 k = abs(uv - end);
    float fold = k.x + k.y * (0.6 + 0.7 * fract(seed * 0.73)) - (0.10 + 0.07 * fract(seed * 0.29));
    float side = end.y > 0.5 ? -1.0 : 1.0;
    c *= 1.0 + smoothstep(0.35, 1.0, wear) * 0.20 * side * (exp(-pow((fold - 0.004) / 0.004, 2.0)) - exp(-pow((fold + 0.004) / 0.005, 2.0)));
    return c;
}
