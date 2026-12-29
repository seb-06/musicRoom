vec3 ramp(vec3 c0, vec3 c1, vec3 c2, vec3 c3, vec3 c4, float t) {
    t = clamp(t, 0.0, 1.0) * 4.0;
    return t < 1.0 ? mix(c0, c1, t) : t < 2.0 ? mix(c1, c2, t - 1.0) : t < 3.0 ? mix(c2, c3, t - 2.0) : mix(c3, c4, t - 3.0);
}
vec3 ambient(float t) { return ramp(a0.rgb, a1.rgb, a2.rgb, a3.rgb, a4.rgb, t); }
vec3 glow(float t) { return ramp(g0.rgb, g1.rgb, g2.rgb, g3.rgb, g4.rgb, t); }
vec3 wood(float t) { return ramp(w0.rgb, w1.rgb, w2.rgb, w3.rgb, w4.rgb, t); }
vec3 shade(vec3 d) { return mix(mix(ambient(d.r), wood(d.r), d.b), glow(d.r), d.g); }
