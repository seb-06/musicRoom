#version 450
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float angle;
    float raised;
    float lever;
    float curved;
    float grid;
    vec4 frame;
};

#include "geometry.glsl"

const float HUB = 13.6;
const float REACH = 25.6;
const float TUBE = 0.42;
const float PARKED = -0.0698;
const vec2 SHELL = vec2(0.9272, 0.3746);

const float BLACK = 0.0, STEEL = 1.0, CHROME = 2.0, ACCENT = 3.0, IVORY = 4.0;

float ball(vec3 p, float r) { return length(p) - r; }

float block(vec3 p, vec3 b, float r) {
    vec3 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

float disc(vec2 across, float along, float r, float h, float round_) {
    vec2 d = vec2(length(across) - r, abs(along) - h) + round_;
    return min(max(d.x, d.y), 0.0) + length(max(d, 0.0)) - round_;
}

float rod(vec3 p, vec3 a, vec3 b, float r) {
    vec3 pa = p - a, ba = b - a;
    return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}

void add(inout vec2 hit, float d, float material) {
    if (d < hit.x)
        hit = vec2(d, material);
}

float tilt(float height) { return (mix(-0.45, 0.80, height)) / REACH; }

float sideways(float along) {
    float v = clamp((along / REACH - 0.08) / 0.753, 0.0, 1.0);
    return 1.72 * v + curved * 1.9 * sin(3.14159265 * v * v * (1.5 - 0.5 * v));
}

vec3 local(vec3 p, float a) {
    float s = sin(a), c = cos(a);
    return vec3(p.x * s - p.z * c, p.y, p.x * c + p.z * s);
}

vec2 moving(vec3 p) {
    vec2 hit = vec2(1e3, BLACK);
    vec3 q = local(p, angle);

    add(hit, disc(q.xz, q.y + 0.10, 1.62, 1.10, 0.16), STEEL);
    add(hit, disc(q.xz, q.y - 1.06, 0.80, 0.14, 0.10), IVORY);

    q.y -= tilt(raised) * q.x;
    add(hit, disc(q.yz, q.x + 2.6, 0.46, 1.4, 0.02), CHROME);
    add(hit, disc(q.yz, q.x + 4.60, 1.62, 1.45, 0.22), BLACK);
    add(hit, disc(q.yz, q.x + 3.05, 1.20, 0.30, 0.12), IVORY);

    float bend = sideways(q.x);
    float slope = (sideways(q.x + 0.05) - sideways(q.x - 0.05)) * 10.0;
    float tube = length(vec2((q.z - bend) / sqrt(1.0 + slope * slope), q.y)) - TUBE;
    add(hit, max(tube, max(0.9 - q.x, q.x - 21.35)) * 0.9, CHROME);

    vec2 t = vec2(q.x - REACH, q.z);
    vec3 h = vec3(t.x * SHELL.x - t.y * SHELL.y, q.y, t.x * SHELL.y + t.y * SHELL.x);
    if (h.x > -7.5) {
        add(hit, disc(h.yz, h.x + 4.70, 0.62, 0.50, 0.12), STEEL);
        float half_ = mix(0.60, 1.10, smoothstep(-4.1, -2.0, h.x));
        add(hit, block(vec3(h.x + 1.72, h.y, h.z), vec3(2.42, 0.30, half_), 0.24) * 0.9, ACCENT);
        add(hit, block(h - vec3(-0.80, -0.86, 0.0), vec3(1.15, 0.62, 0.74), 0.14), BLACK);
        add(hit, rod(h, vec3(0.05, -1.30, 0.0), vec3(0.0, -1.70, 0.0), 0.10), IVORY);
        add(hit, rod(h, vec3(-0.9, 0.02, 0.9), vec3(-0.5, 0.20, 2.15), 0.16), CHROME);
    }
    return hit;
}

vec2 fixed_(vec3 p) {
    vec2 hit = vec2(1e3, BLACK);
    float floor_ = DECK + 1.3 - HUB;
    add(hit, disc(p.xz, p.y - floor_ - 1.30, 2.05, 1.30, 0.18), BLACK);

    float under = tilt(lever) * 3.7 - TUBE - 0.22 - 0.55 * (1.0 - lever);
    vec3 q = local(p, -0.50);
    float around = clamp(atan(q.z, q.x), -0.58, 0.58);
    add(hit, length(vec3(q.x - 3.7 * cos(around), q.y - under, q.z - 3.7 * sin(around))) - 0.22, CHROME);
    float top = under - floor_;
    add(hit, disc(q.xz - vec2(3.7, 0.0), q.y - floor_ - top * 0.5, 0.32, top * 0.5, 0.02), STEEL);

    vec3 k = p - vec3(3.35, floor_ + 0.62, -1.30);
    add(hit, block(k, vec3(0.52, 0.64, 0.70), 0.20), STEEL);
    float up = mix(0.12, 1.02, lever);
    vec3 tip = vec3(0.0, sin(up), -cos(up)) * 3.5;
    add(hit, rod(k, vec3(0.0, 0.2, 0.0), tip, 0.18), CHROME);
    add(hit, rod(k, tip * 0.94, tip * 1.16, 0.38), ACCENT);

    vec3 r = local(p - vec3(0.0, DECK - HUB, 0.0), PARKED) - vec3(15.6, 0.0, sideways(15.6));
    float cradle = HUB - DECK + tilt(0.62) * 15.6 - TUBE - 0.22;
    add(hit, disc(r.xz, r.y - 0.20, 1.05, 0.20, 0.12), STEEL);
    add(hit, disc(r.xz, r.y - cradle * 0.5, 0.34, cradle * 0.5, 0.02), STEEL);
    add(hit, block(r - vec3(0.0, cradle - 0.04, 0.0), vec3(0.36, 0.26, 1.02), 0.16), BLACK);
    add(hit, block(vec3(r.x, r.y - cradle - 0.42, abs(r.z) - 0.80), vec3(0.36, 0.62, 0.24), 0.16), BLACK);
    return hit;
}

vec2 scene(vec3 w) {
    vec3 p = w - vec3(PIVOT.x, HUB, PIVOT.y);
    vec2 a = moving(p), b = fixed_(p);
    return a.x < b.x ? a : b;
}

vec3 normal(vec3 p) {
    const vec2 e = vec2(1.0, -1.0) * 0.006;
    return normalize(e.xyy * scene(p + e.xyy).x + e.yyx * scene(p + e.yyx).x + e.yxy * scene(p + e.yxy).x + e.xxx * scene(p + e.xxx).x);
}

vec3 paint(vec3 p, float material) {
    vec3 n = normal(p);
    int side = n.y > 0.90 ? 2 : n.y > 0.42 ? 3 : n.x > 0.30 ? 1 : 0;
    if (material == CHROME)
        side = n.y > 0.93 ? 2 : n.y > 0.72 ? 3 : n.y > 0.30 ? 1 : 0;
    vec2 flat_[4];
    if (material == BLACK)
        flat_ = vec2[4](vec2(0.10, 0.0), vec2(0.15, 0.10), vec2(0.21, 0.04), vec2(0.40, 0.22));
    else if (material == STEEL)
        flat_ = vec2[4](vec2(0.20, 0.0), vec2(0.30, 0.16), vec2(0.42, 0.10), vec2(0.66, 0.35));
    else if (material == CHROME)
        flat_ = vec2[4](vec2(0.18, 0.0), vec2(0.50, 0.10), vec2(0.62, 0.12), vec2(0.96, 0.40));
    else if (material == ACCENT)
        flat_ = vec2[4](vec2(0.16, 1.0), vec2(0.22, 1.0), vec2(0.32, 1.0), vec2(0.84, 0.95));
    else
        flat_ = vec2[4](vec2(0.52, 0.06), vec2(0.62, 0.20), vec2(0.82, 0.18), vec2(0.96, 0.35));
    return vec3(flat_[side], 0.0);
}

float shadow(vec3 p) {
    const vec3 dir = normalize(vec3(0.34, 1.0, 0.24));
    float t = 0.12, light = 1.0;
    for (int i = 0; i < 26; i++) {
        float d = scene(p + dir * t).x;
        light = min(light, 0.5 + 9.0 * d / (0.30 + t * 0.12));
        if (light < 0.0 || t > 9.0)
            break;
        t += clamp(d, 0.10, 0.9);
    }
    return 1.0 - smoothstep(0.0, 1.0, light);
}

vec4 trace(vec2 at) {
    vec2 s = (at - CENTRE) / FOCAL;
    vec3 ray = normalize(vec3(s.x, -s.y * COS - SIN, -s.y * SIN + COS));
    float t = (EYE.y - 16.2) / -ray.y, end = (EYE.y - DECK) / -ray.y;
    for (int i = 0; i < 70 && t < end; i++) {
        vec2 hit = scene(EYE + ray * t);
        if (hit.x < 0.004)
            return vec4(paint(EYE + ray * t, hit.y), 1.0);
        t += hit.x;
    }
    vec3 p = EYE + ray * ((EYE.y - SPINDLE.y) / -ray.y);
    if (distance(p.xz, SPINDLE.xz) > PLATTER) {
        vec2 o = EYE.xz - SPINDLE.xz;
        float a = dot(ray.xz, ray.xz), b = dot(o, ray.xz), h = b * b - a * (dot(o, o) - PLATTER * PLATTER);
        float side = h > 0.0 ? EYE.y - ray.y * (b + sqrt(h)) / a : 0.0;
        if (h > 0.0 && side > DECK && side < SPINDLE.y)
            return vec4(0.0);
        p = EYE + ray * end;
        if (p.x > PLINTH.y || p.z < PLINTH.z)
            return vec4(0.0);
    }
    return vec4(0.03, 0.0, 0.2, 1.0) * shadow(p) * 0.45;
}

void main() {
    vec2 at = frame.xy + qt_TexCoord0 * frame.zw;
    vec2 px = vec2(dFdx(at.x), dFdy(at.y));
    int n = int(grid);
    vec4 sum = vec4(0.0);
    for (int y = 0; y < n; y++)
        for (int x = 0; x < n; x++)
            sum += trace(at + ((vec2(x, y) + 0.5) / grid - 0.5) * px);
    fragColor = sum / (grid * grid) * qt_Opacity;
}
