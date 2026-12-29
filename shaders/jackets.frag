#version 450
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float grid;
    float boxed;
    float count;
    float solid;
    float drawn;
    float leaves;
    vec4 area;
    vec4 foliage;
    mat4 two;
    vec4 a0; vec4 a1; vec4 a2; vec4 a3; vec4 a4;
    vec4 g0; vec4 g1; vec4 g2; vec4 g3; vec4 g4;
    vec4 w0; vec4 w1; vec4 w2; vec4 w3; vec4 w4;
};
layout(binding = 1) uniform sampler2D covers;
layout(binding = 2) uniform sampler2D plant;

#include "geometry.glsl"
#include "ramps.glsl"
#include "sheet.glsl"
#include "cell.glsl"
#include "print.glsl"

vec2 uv, step_;

void find(mat3 plane, vec2 p) {
    vec3 q = plane * vec3(p, 1.0);
    uv = q.xy / q.z;
    step_ = (abs(plane[0].xy - uv * plane[0].z) + abs(plane[1].xy - uv * plane[1].z)) / abs(q.z);
}

float inked(float d) { return clamp(d / grid + 0.5, 0.0, 1.0); }

float dark(float below, bool first) {
    float at = below / (first ? 170.0 : 38.0);
    return first ? 0.30 * clamp((at - 0.35) / 0.65, 0.0, 1.0) : at < 0.35 ? 0.05 * max(at, 0.0) / 0.35 : mix(0.05, 0.78, min(1.0, (at - 0.35) / 0.65));
}

float shadowed(mat3 plane, vec2 p, float reach) {
    find(plane, p);
    float beside = (uv.x - 1.0 - reach) / step_.x, over = -uv.y / step_.y;
    return clamp(0.96 - (max(beside, over / 0.45) - 2.0) / 30.8, 0.0, 1.0);
}

float leaf(vec2 p) {
    vec2 at = (p + vec2(7.0, -27.0) - foliage.xy) / foliage.zw;
    if (leaves < 0.5 || at != clamp(at, 0.0, 1.0))
        return 0.0;
    float sum = 0.0;
    for (int i = 0; i < 9; i++)
        sum += textureLod(plant, at + (vec2(float(i % 3), float(i / 3)) - 1.0) * 1.6 / foliage.zw, 0.0).a;
    return sum / 9.0;
}

vec4 classic(int i, vec2 p, vec2 tone, float shadow) {
    tone.x *= 1.0 - 0.20 * clamp(length((p / vec2(1920.0, 1080.0) - 0.5) * vec2(1.25, 1.1)) * 1.55 - 0.45, 0.0, 1.0);
    vec2 a = clamp(uv / (step_ * grid) + 0.5, 0.0, 1.0) * clamp((1.0 - uv) / (step_ * grid) + 0.5, 0.0, 1.0);
    vec3 plain = shade(vec3(tone, 0.0)), c;
    vec2 in_ = uv / step_, off = (1.0 - uv) / step_;
    float sheet = a.x * a.y, high, wide;
    if (boxed > 0.5) {
        c = pressed(cell(4 + i, uv, 0.0), plain, 0.30);
        c = mix(c, glow(0.80), 0.10 * smoothstep(0.35, 0.0, uv.y)) * (1.0 - 0.86 * dark(in_.y, i == 0));
        high = 0.9, wide = 0.8;
    } else {
        c = pressed(cell(i, uv, 0.0), i == 0 ? blank(uv) : plain, 0.30);
        c *= mix(0.72, 0.98, smoothstep(1.05, 0.0, uv.y));
        c = mix(c, glow(0.80), (i == 0 ? 0.20 : 0.10) * smoothstep(0.62, 0.0, distance(uv, vec2(0.62, -0.05))));
        c = mix(c, ambient(0.85), 0.30 * (1.0 - smoothstep(0.002, 0.007, min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y)))));
        c += (1.0 - smoothstep(0.0, 0.010, abs(uv.x - 0.022))) * 0.035;
        c *= 1.0 - 0.80 * 0.60 * shadow;
        high = 0.8, wide = 1.2;
    }
    vec4 o = vec4(c, 1.0) * sheet;
    float rim = inked(high - abs(in_.y)) * inked(in_.x + high) * inked(off.x + high);
    vec3 light = boxed > 0.5 ? shade(vec3(min(1.0, tone.x + 0.34), tone.y * 0.8, 0.1)) : shade(vec3(min(1.0, tone.x + 0.34), tone.y, 0.0));
    o = mix(o, vec4(light, 1.0), rim);
    float side = inked(wide - abs(off.x)) * inked(in_.y + wide) * inked(off.y + wide);
    vec3 edge = boxed > 0.5 ? shade(vec3(max(0.03, tone.x - 0.2), 0.0, 0.2)) : shade(vec3(max(0.0, tone.x - 0.16), 0.0, 0.2));
    return mix(o, vec4(edge, 1.0), side);
}

vec4 jacket(int i, vec2 p, float shadow) {
    vec2 at = (uv - SHEET.xy) / SHEET.zw;
    if (at != clamp(at, 0.0, 1.0))
        return vec4(0.0);
    float lod = max(0.0, log2(max(step_.x, step_.y) * grid / SHEET.z * float(textureSize(covers, 0).x) * 0.25));
    int slot = boxed > 0.5 ? 4 + i : i;
    vec4 s = cell(slot, at, lod);
    if (s.a < 0.004)
        return vec4(0.0);
    vec3 c = settled(s.rgb / s.a, two[slot % 4][slot / 4]);
    if (boxed > 0.5) {
        c = mix(c, glow(0.85), 0.10 * smoothstep(0.30, 0.0, uv.y));
        c *= 1.0 - 0.86 * dark(uv.y / step_.y, i == 0);
    } else {
        c *= mix(0.74, 1.0, smoothstep(1.05, 0.0, uv.y));
        c = mix(c, glow(0.85), (i == 0 ? 0.18 : 0.10) * smoothstep(0.62, 0.0, distance(uv, vec2(0.62, -0.05))));
        c *= 1.0 - 0.52 * shadow;
        c *= 1.0 - 0.34 * leaf(p);
    }
    return vec4(c, 1.0) * s.a;
}

void main() {
    vec2 p = area.xy + qt_TexCoord0 * area.zw;
    vec4 sum = vec4(0.0);
    for (int i = 0; float(i) < count && sum.a < 0.996; i++) {
        float shadow = boxed < 0.5 && i > 0 ? shadowed(SLEEVES[i - 1], p, drawn > 0.5 ? 0.018 : 0.0) : 0.0;
        if (boxed > 0.5)
            find(CRATE[i], p);
        else
            find(SLEEVES[i], p);
        if (uv.x < -0.05 || uv.x > 1.1 || uv.y < -0.1 || uv.y > 1.05)
            continue;
        vec4 one = drawn > 0.5 ? jacket(i, p, shadow) : classic(i, p, boxed > 0.5 ? TONES[i] : PLAIN[i], shadow);
        sum += one * (1.0 - sum.a);
    }
    if (sum.a > 0.98)
        sum /= sum.a;
    fragColor = (solid > 0.5 ? vec4(0.0, 0.0, 1.0, 1.0) * sum.a : sum) * qt_Opacity;
}
