vec3 printed(vec3 c, float amount) {
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    return mix(c, mix(ambient(l * 0.95), c, 0.5), amount);
}

vec3 blank(vec2 uv) {
    return shade(vec3(0.42 + 0.18 * uv.y, smoothstep(0.31, 0.30, distance(uv, vec2(0.5, 0.46))) * 0.9, 0.1));
}

vec3 record(vec2 r, float dist, float px) {
    float ang = atan(r.y, r.x), turned = ang + spin;
    float c = cos(spin), s = sin(spin);
    vec2 l = mat2(c, s, -s, c) * r;
    float rings = noise(vec2(dist * 9.0, 3.0)) * 0.6 + noise(vec2(dist * 27.0, 9.0)) * 0.4;
    rings = mix(0.5, rings, clamp(0.12 / px, 0.0, 1.0));
    float wobble = noise(vec2(cos(turned), sin(turned)) * 2.2 + dist * 0.12);
    float warm = pow(max(0.0, cos(ang - 0.62)), 26.0) + 0.55 * pow(max(0.0, cos(ang - 0.30)), 90.0);
    float warm2 = pow(max(0.0, cos(ang - 0.62 - 3.14159)), 34.0) * 0.55;
    float cool = pow(max(0.0, cos(ang - 2.05)), 20.0) + 0.6 * pow(max(0.0, cos(ang - 2.05 + 3.14159)), 24.0);
    float body = smoothstep(5.4, 7.0, dist) * (0.62 + 0.5 * rings) * (0.75 + 0.5 * wobble);

    vec3 v = ambient(0.055 + 0.05 * rings + 0.30 * cool * body);
    float lift = 0.0;
    if (vinyl > 2.5) {
        v = printed(mix(blank(vec2(l.x, -l.y) / (2.0 * RADIUS) + 0.5), art(vec2(l.x, -l.y) / (2.0 * RADIUS) + 0.5, 0.0).rgb, art(vec2(0.5), 0.0).a), 0.25);
        v = v * (0.66 + 0.22 * rings) + ambient(0.8) * 0.16 * cool * body;
    } else if (vinyl > 1.5) {
        vec2 q = l * 0.16;
        float swirl = noise(q + 2.4 * vec2(noise(q * 1.3 + 3.0), noise(q * 1.3 + 11.0)));
        v = mix(glow(0.22 + 0.16 * rings), ambient(0.70 + 0.12 * rings), smoothstep(0.42, 0.60, swirl)) + ambient(0.8) * 0.14 * cool * body;
    } else if (vinyl > 0.5) {
        v = glow(0.20 + 0.14 * rings + 0.10 * wobble) + ambient(0.8) * 0.16 * cool * body;
    }
    v = mix(v, glow(0.42 + 0.30 * rings + (vinyl > 0.5 ? 0.18 : 0.0)), clamp((warm + warm2) * body, 0.0, 1.0) * 0.78);
    for (int i = 0; i < 4; i++) {
        float gap = 7.6 + float(i) * 1.95;
        v = mix(v, vinyl > 0.5 ? v * 0.62 : ambient(0.035), 0.75 * (1.0 - smoothstep(0.05, 0.05 + px, abs(dist - gap))));
    }
    v = mix(v, ambient(0.42), 0.6 * (1.0 - smoothstep(0.05, 0.05 + px, abs(dist - RADIUS + 0.12))));

    if (vinyl < 2.5) {
        vec2 uv = vec2(l.x, -l.y) / 10.4 + 0.5;
        vec4 print = art(uv, 1.0);
        vec3 label = mix(blank(uv), printed(print.rgb / max(print.a, 0.004), 0.22), print.a) * 0.94;
        label = mix(label, glow(0.85), 0.10 * smoothstep(0.0, 5.0, r.x));
        v = mix(v, ambient(0.04), 1.0 - smoothstep(5.25, 5.25 + px, dist));
        v = mix(v, label, 1.0 - smoothstep(5.05, 5.05 + px, dist));
    }
    v = mix(v, ambient(0.06), 1.0 - smoothstep(0.30, 0.30 + px, dist));
    return mix(ambient(0.88), v, smoothstep(0.17, 0.17 + px, dist));
}
