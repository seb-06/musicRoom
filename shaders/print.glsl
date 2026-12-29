vec3 printed(vec3 c, float amount) {
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    return mix(c, mix(ambient(l * 0.95), c, 0.5), amount);
}

vec3 blank(vec2 uv) {
    return shade(vec3(0.42 + 0.18 * uv.y, smoothstep(0.31, 0.30, distance(uv, vec2(0.5, 0.46))) * 0.9, 0.1));
}

vec3 settled(vec3 c, float two) {
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    vec3 low = ambient(0.05), high = mix(ambient(0.96), glow(0.96), 0.40);
    vec3 all = mix(low + c * (high - low), mix(ambient(0.04 + 0.92 * l), glow(0.04 + 0.92 * l), 0.45 * smoothstep(0.30, 0.90, l)), 0.15);
    return two > 0.0 ? mix(all, mix(ambient(0.04 + 0.92 * l), glow(0.04 + 0.90 * l), 0.92 * smoothstep(0.22, 0.72, l)), min(two, 1.0)) : all;
}

vec3 pressed(vec4 s, vec3 plain, float amount) {
    vec3 c = s.rgb / max(s.a, 0.004);
    return mix(plain, drawn > 0.5 ? settled(c, drawn - 1.0) : printed(c, amount), s.a);
}
