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
const float TUBE = 0.50;
const float PARKED = -0.0698;
const float CLIP = 15.2;
const float RESTED = 0.30;
const vec2 SHELL = vec2(0.9272, 0.3746);

const float POST = 0.0, PIVOT_ = 1.0, WEIGHT = 2.0, STUB = 3.0, TUBE_ = 4.0, COLLAR = 5.0, HEAD = 6.0, BLOCK = 7.0, STEM = 8.0, KNOB = 9.0, DARK = 10.0, FOOT = 11.0;
const vec3 MOUNT = vec3(3.35, 0.0, -0.7);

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
    vec2 hit = vec2(1e3, DARK);
    vec3 q = local(p, angle);
    add(hit, disc(q.xz, q.y + 0.10, 1.95, 1.15, 0.06), PIVOT_);

    q.y -= tilt(raised) * q.x;
    add(hit, disc(q.yz, q.x + 2.9, 0.55, 1.3, 0.02), STUB);
    add(hit, disc(q.yz, q.x + 4.9, 1.85, 1.45, 0.08), WEIGHT);

    float bend = sideways(q.x);
    float slope = (sideways(q.x + 0.05) - sideways(q.x - 0.05)) * 10.0;
    float tube = length(vec2((q.z - bend) / sqrt(1.0 + slope * slope), q.y)) - TUBE;
    add(hit, max(tube, max(1.2 - q.x, q.x - 21.35)) * 0.9, TUBE_);

    vec2 t = vec2(q.x - REACH, q.z);
    vec3 h = vec3(t.x * SHELL.x - t.y * SHELL.y, q.y, t.x * SHELL.y + t.y * SHELL.x);
    if (h.x > -7.5) {
        add(hit, disc(h.yz, h.x + 4.75, 0.74, 0.62, 0.05), COLLAR);
        float half_ = mix(0.66, 1.22, smoothstep(-4.1, -2.0, h.x));
        add(hit, block(vec3(h.x + 1.72, h.y, h.z), vec3(2.42, 0.36, half_), 0.10) * 0.9, HEAD);
        add(hit, block(h - vec3(-0.80, -0.92, 0.0), vec3(1.20, 0.62, 0.84), 0.06), BLOCK);
        add(hit, rod(h, vec3(-0.9, 0.02, 0.9), vec3(-0.5, 0.16, 2.25), 0.20), HEAD);
    }
    return hit;
}

vec3 stand(vec3 p) {
    vec3 r = local(p, PARKED) - vec3(CLIP, 0.0, sideways(CLIP));
    vec2 way = normalize(vec2(0.1, sideways(CLIP + 0.05) - sideways(CLIP - 0.05)));
    return vec3(dot(r.xz, way), r.y, dot(r.xz, vec2(-way.y, way.x)));
}

void rest(inout vec2 hit, vec3 p) {
    vec3 r = stand(p);
    float ground = DECK - HUB, seat = tilt(RESTED) * CLIP - TUBE, half_ = (seat - 0.3 - ground) * 0.5;
    add(hit, disc(r.xz, r.y - ground - 0.22, 1.25, 0.22, 0.05), FOOT);
    add(hit, disc(r.xz, r.y - ground - half_, 0.42, half_, 0.02), FOOT);
    add(hit, block(r - vec3(0.0, seat - 0.24, 0.0), vec3(0.50, 0.22, 1.06), 0.06), DARK);
    add(hit, block(r - vec3(0.0, seat + 0.14, 0.84), vec3(0.50, 0.60, 0.22), 0.06), DARK);
    add(hit, block(r - vec3(0.0, seat - 0.08, -0.84), vec3(0.50, 0.38, 0.22), 0.06), DARK);
}

vec2 fixed_(vec3 p) {
    vec2 hit = vec2(1e3, DARK);
    float floor_ = DECK + 1.3 - HUB;
    add(hit, disc(p.xz, p.y - floor_ - 1.20, 1.45, 1.35, 0.04), POST);

    float under = tilt(lever) * 3.2 - TUBE - 0.26 - 0.55 * (1.0 - lever);
    vec3 q = local(p, -0.44);
    float around = clamp(atan(q.z, q.x), -0.52, 0.52);
    add(hit, length(vec3(q.x - 3.2 * cos(around), q.y - under, q.z - 3.2 * sin(around))) - 0.26, DARK);
    float top = under - floor_;
    add(hit, disc(q.xz - vec2(3.2, 0.0), q.y - floor_ - top * 0.5, 0.40, top * 0.5, 0.02), DARK);

    vec3 k = p - vec3(MOUNT.x, floor_, MOUNT.z);
    add(hit, disc(k.xz, k.y - 0.85, 0.95, 0.85, 0.05), POST);
    float up = mix(-0.06, 0.78, lever);
    vec3 way = vec3(0.24 * cos(up), sin(up), -0.97 * cos(up));
    k.y -= 1.05;
    add(hit, rod(k, vec3(0.0), way * 3.5, 0.27), STEM);
    add(hit, rod(k, way * 3.4, way * 4.2, 0.56), KNOB);

    rest(hit, p);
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

vec3 lid(float r, float edge, vec2 face, vec2 rim) {
    return vec3(r > edge ? rim : face, 0.05);
}

vec3 paint(vec3 at, float part) {
    vec3 p = at - vec3(PIVOT.x, HUB, PIVOT.y);
    vec3 n = normal(at);
    bool up = n.y > 0.62;
    float across = smoothstep(-0.95, 0.95, n.x);
    if (part == PIVOT_) {
        if (up)
            return lid(length(p.xz), 1.76, vec2(0.62, 0.18), vec2(0.90, 0.42));
        return vec3(mix(vec2(0.26, 0.0), vec2(0.50, 0.16), across), 0.1);
    }
    if (part == POST) {
        vec2 off = length(p.xz) < 2.0 ? p.xz : p.xz - MOUNT.xz;
        if (up)
            return lid(length(off), 0.78, vec2(0.44, 0.12), vec2(0.74, 0.36));
        return vec3(mix(vec2(0.14, 0.0), vec2(0.30, 0.10), across), 0.1);
    }
    if (part == FOOT) {
        if (up)
            return lid(length(stand(p).xz), 1.04, vec2(0.44, 0.12), vec2(0.74, 0.36));
        return vec3(mix(vec2(0.20, 0.0), vec2(0.46, 0.14), across), 0.1);
    }
    if (part == WEIGHT) {
        vec3 q = local(p, angle);
        vec3 m = local(n, angle);
        q.y -= tilt(raised) * q.x;
        if (m.x > 0.62)
            return lid(length(q.yz), 1.66, vec2(0.36, 0.10), vec2(0.78, 0.38));
        return vec3(mix(vec2(0.12, 0.0), vec2(0.30, 0.10), smoothstep(-0.2, 0.9, n.y + 0.35 * n.x)), 0.1);
    }
    if (part == STUB)
        return vec3(up ? vec2(0.62, 0.16) : vec2(0.40, 0.06), 0.05);
    if (part == TUBE_)
        return vec3(n.y > 0.30 ? vec2(0.74, 0.22) : vec2(0.42, 0.08), 0.05);
    if (part == COLLAR)
        return vec3(n.y > 0.35 ? vec2(0.34, 0.08) : vec2(0.16, 0.0), 0.1);
    if (part == HEAD || part == KNOB)
        return vec3(n.y > 0.5 ? vec2(0.70, 0.92) : vec2(0.38, 0.92), 0.05);
    if (part == BLOCK)
        return vec3(n.x > 0.5 ? vec2(0.20, 0.06) : vec2(0.10, 0.0), 0.1);
    if (part == STEM)
        return vec3(n.y > 0.35 ? vec2(0.74, 0.22) : vec2(0.42, 0.08), 0.05);
    return vec3(up ? vec2(0.32, 0.08) : n.x > 0.5 ? vec2(0.22, 0.06) : vec2(0.13, 0.0), 0.1);
}

float shadow(vec3 at) {
    const vec3 dir = normalize(vec3(0.30, 1.0, 0.20));
    vec3 p = at - vec3(PIVOT.x, HUB, PIVOT.y);
    float t = 0.12, light = 1.0;
    for (int i = 0; i < 24; i++) {
        vec2 hit = moving(p + dir * t);
        rest(hit, p + dir * t);
        float d = hit.x;
        light = min(light, 0.5 + 5.0 * d / (0.5 + t * 0.10));
        if (light < 0.0 || t > 8.5)
            break;
        t += clamp(d, 0.12, 0.9);
    }
    return 1.0 - smoothstep(0.0, 1.0, light);
}

vec4 trace(vec2 at) {
    vec2 s = (at - CENTRE) / FOCAL;
    vec3 ray = normalize(vec3(s.x, -s.y * COS - SIN, -s.y * SIN + COS));
    float t = (EYE.y - 17.4) / -ray.y, end = (EYE.y - DECK) / -ray.y;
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
    return vec4(0.03, 0.0, 0.2, 1.0) * shadow(p) * 0.38;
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
