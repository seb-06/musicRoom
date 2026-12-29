vec3 aura(float on) {
    vec3 w = 0.5 + 0.5 * cos(time * 0.2007129 + on + vec3(0.0, 2.0943951, 4.1887902));
    w *= w * w;
    return (l0.rgb * w.x + l1.rgb * w.y + l2.rgb * w.z) / (w.x + w.y + w.z);
}

vec3 globed(vec2 p, vec3 c, float on) {
    vec2 o = (p - BALL.xy) / BALL.z;
    float dist = length(o);
    if (on <= 0.0 || dist > 1.02)
        return c;
    vec3 tint = mix(aura(-0.7), aura(0.7), smoothstep(-0.75, 0.75, o.x * 0.55 + o.y * 0.83));
    vec3 ball = mix(tint, vec3(1.0), 0.50 * smoothstep(1.02, 0.10, length(o - vec2(0.06, 0.10))));
    ball = mix(ball, tint * 0.90, 0.55 * smoothstep(0.82, 1.0, dist));
    return mix(c, ball, on);
}

vec3 lit(vec3 c, vec3 light) {
    return c + (1.0 - c) * (1.0 - exp(-1.2 * light));
}

vec3 lamplit(vec2 p, vec3 c, float inside, float bulb, float ball) {
    if (bulb > 0.0) {
        vec2 v = p - LAMP.xy;
        float along = dot(v, LAMP.zw), across = abs(dot(v, vec2(-LAMP.w, LAMP.z)));
        if (along > -30.0) {
            float wide = 62.0 + 0.50 * max(along, 0.0), soft = 6.0 + 0.10 * max(along, 0.0);
            float beam = (0.62 * (1.0 - smoothstep(wide - soft, wide + soft, across)) + 0.38 * (1.0 - smoothstep(wide * 0.62 - soft, wide * 0.62 + soft, across)));
            beam *= smoothstep(-6.0, 26.0, along) * exp(-max(along, 0.0) / 640.0) * bulb;
            c = lit(c, (glow(0.82) * c * 1.15 + glow(0.74) * 0.13) * beam * mix(0.16, 1.0, inside));
        }
    }
    if (ball > 0.0) {
        float off = max(length((p - BALL.xy) * vec2(1.0, p.y > BALL.y ? 1.12 : 1.0)) - BALL.z, 0.0);
        float near = exp(-off / 165.0) * ball;
        vec3 tint = mix(aura(-0.7), aura(0.7), smoothstep(-150.0, 150.0, (p.x - BALL.x) * 0.55 + (p.y - BALL.y) * 0.83));
        c = lit(c, (tint * c * 1.15 + tint * 0.17) * near * mix(0.55, 1.0, inside));
    }
    return c;
}
