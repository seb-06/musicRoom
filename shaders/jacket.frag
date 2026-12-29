#version 450
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float size;
    float wear;
    float bare;
    float flatOnly;
    float girth;
    float lid;
    float peek;
    vec4 ground;
    vec4 spot;
};
layout(binding = 1) uniform sampler2D source;

#include "noise.glsl"
#include "sheet.glsl"

const float WIDE = 31.0;
const vec3 CORE = vec3(0.93, 0.90, 0.85);
const vec3 INSIDE = vec3(0.07, 0.06, 0.06);

float seed;
float pixel;

float pick(float k) { return hash(vec2(k * 7.31 + seed * 41.0, seed * 97.0 - k * 3.17)); }
float zigzag(float x) { return abs(fract(x) - 0.5) * 2.0; }
float inked(float d) { return clamp(d / pixel + 0.5, 0.0, 1.0); }
float grey(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float from(float start) { return smoothstep(start, start + 0.30, wear); }

vec3 painted(vec2 uv) {
    const int R = 7;
    const float ZETA = 0.29, ETA = 3.74;
    vec4 mean[8];
    vec3 square[8];
    for (int k = 0; k < 8; k++) {
        mean[k] = vec4(0.0);
        square[k] = vec3(0.0);
    }
    for (int y = -R; y <= R; y++) {
        for (int x = -R; x <= R; x++) {
            vec2 v = vec2(float(x), float(y)) / float(R);
            float far = dot(v, v);
            if (far > 1.0)
                continue;
            vec3 c = textureLod(source, clamp(uv + vec2(float(x), float(y)) / size, 0.002, 0.998), 0.0).rgb;
            float w[8];
            float sum = 0.0;
            for (int turn = 0; turn < 2; turn++) {
                float xx = ZETA - ETA * v.x * v.x, yy = ZETA - ETA * v.y * v.y;
                vec4 z = max(vec4(v.y + xx, -v.x + yy, -v.y + xx, v.x + yy), 0.0);
                z *= z;
                w[turn] = z.x;
                w[turn + 2] = z.y;
                w[turn + 4] = z.z;
                w[turn + 6] = z.w;
                sum += z.x + z.y + z.z + z.w;
                v = 0.70710678 * vec2(v.x - v.y, v.x + v.y);
            }
            float g = exp(-3.125 * far) / sum;
            for (int k = 0; k < 8; k++) {
                float much = w[k] * g;
                mean[k] += vec4(c, 1.0) * much;
                square[k] += c * c * much;
            }
        }
    }
    vec4 sum = vec4(0.0);
    for (int k = 0; k < 8; k++) {
        vec3 m = mean[k].rgb / mean[k].w;
        vec3 s = abs(square[k] / mean[k].w - m * m);
        float w = 1.0 / (1.0 + pow(8000.0 * (s.r + s.g + s.b), 4.0));
        sum += vec4(m, 1.0) * w;
    }
    return sum.rgb / sum.w;
}

vec3 stepped(vec3 c) {
    float l = grey(c);
    float at = pow(l, 0.72) * 6.0, low = floor(at);
    float to = pow((low + smoothstep(0.36, 0.64, at - low)) / 6.0, 1.0 / 0.72);
    vec3 even = c * mix(1.0, (to + 0.012) / (l + 0.012), 0.72);
    return clamp(mix(vec3(grey(even)), even, 1.10), 0.0, 1.0);
}

vec3 print(vec2 uv) {
    if (bare > 0.5)
        return mix(ground.rgb, spot.rgb, smoothstep(0.306, 0.303, distance(uv, vec2(0.5, 0.46))));
    vec3 c = painted(uv), sharp = textureLod(source, clamp(uv, 0.002, 0.998), 0.0).rgb;
    return stepped(mix(c, sharp, smoothstep(0.07, 0.19, abs(grey(sharp) - grey(c)))));
}

vec2 corner(int i, vec2 q) { return vec2(i % 2 == 0 ? q.x : WIDE - q.x, i < 2 ? q.y : WIDE - q.y); }

float outline(vec2 q) {
    float d = min(min(q.x, WIDE - q.x), min(q.y, WIDE - q.y));
    if (wear == 0.0)
        return d;
    for (int i = 0; i < 4; i++) {
        float k = float(i);
        vec2 c = corner(i, q);
        float a = 0.785 + (pick(k + 1.0) - 0.5) * 0.7, deep = from(pick(k + 5.0) * 0.62) * (0.35 + 0.85 * pick(k + 9.0));
        float along = dot(c, vec2(-sin(a), cos(a)));
        d = min(d, dot(c, vec2(cos(a), sin(a))) - deep * (0.80 + 0.34 * zigzag(along * 0.55 + k * 0.37)) - 0.05 * wear);
    }
    for (int i = 0; i < 6; i++) {
        float k = float(i) + 20.0;
        float edge = pick(k), at = (0.10 + 0.80 * pick(k + 10.0)) * WIDE;
        vec2 e = edge < 0.42 ? vec2(q.x, q.y) : edge < 0.82 ? vec2(q.y, WIDE - q.x) : vec2(q.x, WIDE - q.y);
        float x = abs(e.x - at) / (0.9 + 1.3 * pick(k + 20.0));
        float deep = from(0.10 + pick(k + 30.0) * 0.70) * (0.08 + 0.26 * pick(k + 40.0));
        d = min(d, e.y - deep * max(0.0, 1.0 - x * x) * step(x, 1.0));
    }
    return d;
}

vec3 dented(vec3 c, vec2 q) {
    for (int i = 0; i < 4; i++) {
        float k = float(i);
        vec2 e = corner(i, q);
        float a = 0.785 + (pick(k + 1.0) - 0.5) * 0.7, on = from(pick(k + 5.0) * 0.62), deep = on * (0.35 + 0.85 * pick(k + 9.0));
        if (on == 0.0)
            continue;
        a += (pick(k + 13.0) - 0.5) * 0.45;
        float s = dot(e, vec2(cos(a), sin(a))), along = dot(e, vec2(-sin(a), cos(a)));
        float fold = deep * 2.0 + 0.45 + 0.05 * sin(along * 1.3 + k * 2.0);
        float flap = inked(fold - s);
        c = mix(c, i < 2 ? mix(c, vec3(1.0), 0.13) : c * 0.74, flap * min(1.0, on * 1.5));
        float line = 0.055 * on * smoothstep(1.0, 0.2, abs(along) / (fold + 0.4));
        c = mix(c, CORE, inked(line - abs(s - fold)) * 0.85 * on);
        c = mix(c, c * 0.72, inked(line * 0.9 - abs(s - fold - 0.10)) * 0.7 * on);
    }
    for (int i = 0; i < 6; i++) {
        float k = float(i) + 20.0;
        float edge = pick(k), at = (0.10 + 0.80 * pick(k + 10.0)) * WIDE;
        float on = from(0.10 + pick(k + 30.0) * 0.70);
        if (on == 0.0)
            continue;
        vec2 e = edge < 0.42 ? vec2(q.x, q.y) : edge < 0.82 ? vec2(q.y, WIDE - q.x) : vec2(q.x, WIDE - q.y);
        float x = (e.x - at) / (0.9 + 1.3 * pick(k + 20.0)), tilt = 0.5 * (pick(k + 60.0) - 0.5);
        float reach = on * (0.30 + 0.75 * pick(k + 50.0)) * max(0.0, 1.0 - x * x) * (1.0 + tilt * x);
        float inside = inked(reach - e.y);
        c = mix(c, x < tilt ? mix(c, vec3(1.0), 0.12) : c * 0.78, inside);
        c = mix(c, CORE, inked(0.04 * on - abs(e.y - reach)) * smoothstep(0.75, 0.2, abs(x - tilt)) * 0.60);
    }
    return c;
}

vec3 rubbed(vec3 c, vec2 q, float edge) {
    vec2 e = min(q, WIDE - q);
    float along = e.x < e.y ? q.y : q.x + 50.0;
    float near = exp(-length(e) / 2.2);
    float wide = (noise(vec2(along * 0.38, seed * 50.0)) * 0.70 + noise(vec2(along * 1.4, seed * 80.0)) * 0.30 - 0.86 + 0.30 * wear + 0.42 * near * wear) * 0.42;
    return mix(c, CORE, inked(min(wide, 0.15) - edge) * smoothstep(0.0, 0.2, wear) * 0.85);
}

vec3 torn(vec3 c, vec2 q) {
    for (int i = 0; i < 4; i++) {
        float k = float(i) + 60.0;
        float on = from(0.22 + float(i) * 0.17);
        if (on == 0.0)
            continue;
        bool open = i % 2 == 0;
        float at = (0.12 + 0.76 * pick(k)) * WIDE, a = (pick(k + 10.0) - 0.5) * 1.3, far = on * (0.9 + 2.1 * pick(k + 20.0));
        vec2 e = open ? vec2(WIDE - q.x, q.y - at) : vec2(q.y, q.x - at);
        vec2 r = vec2(e.x * cos(a) + e.y * sin(a), e.y * cos(a) - e.x * sin(a));
        r.y += 0.10 * (zigzag(r.x * 1.3 + pick(k + 30.0)) - 0.5) + 0.16 * sin(r.x * 1.1 + k);
        float x = r.x / far, gape = on * (0.13 + 0.16 * pick(k + 40.0)) * max(0.0, 1.0 - x);
        float lip = gape + on * 0.17 * max(0.0, 1.0 - x) * (0.6 + 0.4 * zigzag(r.x * 2.1));
        float here = step(-0.5, x) * step(x, 1.0);
        c = mix(c, c * 0.76, inked(lip + 0.16 - abs(r.y + 0.14)) * here * 0.8);
        c = mix(c, CORE, inked(lip - abs(r.y)) * here);
        c = mix(c, INSIDE, inked(gape - abs(r.y + lip * 0.35)) * here);
        c = mix(c, CORE, inked(0.035 - abs(r.y)) * step(1.0, x) * step(x, 1.45) * 0.6);
    }
    return c;
}

vec3 scratched(vec3 c, vec2 q) {
    float way = 0.5 + 0.9 * pick(200.0), bright = grey(c);
    for (int i = 0; i < 22; i++) {
        float k = float(i) + 210.0;
        float start = (float(i) + pick(k)) / 22.0 * 0.86, on = smoothstep(start, start + 0.12, wear);
        if (on == 0.0)
            continue;
        float a = way + (pick(k + 30.0) - 0.5) * (i % 4 == 3 ? 3.0 : 0.7), far = mix(0.6, 8.5, pow(pick(k + 60.0), 2.2));
        vec2 r = q - vec2(1.5 + 28.0 * pick(k + 90.0), 1.5 + 28.0 * pick(k + 120.0));
        r = vec2(dot(r, vec2(cos(a), -sin(a))), dot(r, vec2(sin(a), cos(a))));
        float x = r.x / far;
        if (abs(x) > 1.0)
            continue;
        float y = r.y - (pick(k + 150.0) - 0.5) * 0.09 * far * (1.0 - x * x);
        float thick = (0.014 + 0.030 * pick(k + 180.0)) * sqrt(1.0 - x * x);
        float much = on * (0.35 + 0.45 * pick(k + 210.0));
        c = mix(c, c * 0.70, inked(thick - abs(y - 0.055)) * min(1.0, thick * 2.6 / pixel) * much * 0.7);
        c = mix(c, bright > 0.68 ? c * 0.62 : CORE, inked(thick - abs(y)) * min(1.0, thick * 2.6 / pixel) * much);
    }
    return c;
}

vec4 lay(vec4 under, vec3 c, float a) { return vec4(c * a, a) + under * (1.0 - a); }

void main() {
    if (flatOnly > 0.5) {
        fragColor = vec4(print(qt_TexCoord0), 1.0) * qt_Opacity;
        return;
    }
    vec2 uv = SHEET.xy + qt_TexCoord0 * SHEET.zw, q = uv * WIDE;
    pixel = SHEET.z * WIDE / size;
    vec3 a = textureLod(source, vec2(0.23, 0.31), 0.0).rgb, b = textureLod(source, vec2(0.71, 0.64), 0.0).rgb, d = textureLod(source, vec2(0.52, 0.12), 0.0).rgb;
    seed = bare > 0.5 ? fract(ground.r * 7.7 + ground.g * 3.1 + girth * 11.0) : fract(dot(a, vec3(12.9898, 78.233, 37.719)) + dot(b, vec3(39.346, 11.135, 83.155)) + dot(d, vec3(73.156, 52.235, 9.151)));

    vec2 back = vec2(girth, -lid) * WIDE;
    float front = outline(q), board = front, inner = front, whole = front;
    for (int i = 1; i <= 8; i++) {
        float far = float(i) / 8.0, there = outline(q - back * far);
        board = far <= 0.25 ? max(board, there) : board;
        inner = far <= 0.75 ? max(inner, there) : inner;
        whole = max(whole, there);
    }
    vec2 edge = vec2(0.999, clamp(uv.y, 0.0, 1.0));
    bool above = q.y < WIDE - q.x && lid > 0.0;
    vec4 o = vec4(0.0);
    if (above) {
        vec3 fold = print(vec2(clamp(uv.x, 0.0, 1.0), 0.004));
        o = lay(o, mix(fold, CORE, 0.34), inked(whole));
        o = lay(o, mix(fold, CORE, 0.62), inked(board));
    } else {
        o = lay(o, CORE * 0.66, inked(whole));
        o = lay(o, INSIDE, inked(inner));
    }
    if (peek > 0.0) {
        float wave = 0.05 * sin(q.y * 0.42 + seed * 20.0) + 0.03 * sin(q.y * 1.1 + seed * 50.0);
        float right = WIDE + peek * WIDE + wave - q.x, high = min(q.y - 0.42, WIDE - 0.42 - q.y);
        float sheet = min(right, high) - 0.12 * max(0.0, 1.0 - (max(right, 0.0) + max(high, 0.0)) / 0.45);
        float shut = clamp((q.x - WIDE) / (peek * WIDE), 0.0, 1.0);
        o = lay(o, CORE * mix(0.62, 0.96, smoothstep(0.0, 0.55, shut)), inked(sheet) * step(WIDE - 2.0, q.x));
    }
    if (!above)
        o = lay(o, CORE * 0.95, inked(board));

    if (front > -pixel) {
        vec3 c = print(clamp(uv, 0.0, 1.0));
        c = mix(c, c * 0.80, inked(0.05 - abs(q.x - 0.62)) * 0.8);
        c = mix(c, vec3(1.0), inked(0.05 - abs(q.x - 0.72)) * 0.16);
        if (wear > 0.0) {
            c = scratched(c, q);
            c = dented(c, q);
            c = rubbed(c, q, front);
            c = torn(c, q);
        }
        if (lid == 0.0)
            c = mix(c, CORE, inked(0.075 - front) * smoothstep(1.2, 0.9, q.y) * 0.55);
        o = lay(o, c, inked(front));
    }
    fragColor = o * qt_Opacity;
}
