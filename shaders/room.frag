#version 450
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float spin;
    float artMix;
    float rain;
    float lamp;
    float hasArt;
    float hasOldArt;
    float snow;
    float fog;
    float cloud;
    float night;
    float flash;
    float moon;
    vec4 a0; vec4 a1; vec4 a2; vec4 a3; vec4 a4;
    vec4 g0; vec4 g1; vec4 g2; vec4 g3; vec4 g4;
    vec4 w0; vec4 w1; vec4 w2; vec4 w3; vec4 w4;
};
layout(binding = 1) uniform sampler2D room;
layout(binding = 2) uniform sampler2D mask;
layout(binding = 3) uniform sampler2D art;
layout(binding = 4) uniform sampler2D oldArt;

#include "geometry.glsl"

vec3 ramp(vec3 c0, vec3 c1, vec3 c2, vec3 c3, vec3 c4, float t) {
    t = clamp(t, 0.0, 1.0) * 4.0;
    return t < 1.0 ? mix(c0, c1, t) : t < 2.0 ? mix(c1, c2, t - 1.0) : t < 3.0 ? mix(c2, c3, t - 2.0) : mix(c3, c4, t - 3.0);
}
vec3 ambient(float t) { return ramp(a0.rgb, a1.rgb, a2.rgb, a3.rgb, a4.rgb, t); }
vec3 glow(float t) { return ramp(g0.rgb, g1.rgb, g2.rgb, g3.rgb, g4.rgb, t); }
vec3 wood(float t) { return ramp(w0.rgb, w1.rgb, w2.rgb, w3.rgb, w4.rgb, t); }
vec3 shade(vec3 d) { return mix(mix(ambient(d.r), wood(d.r), d.b), glow(d.r), d.g); }

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float streaks(vec2 p, float cell, float speed, float len, float width) {
    p = vec2(p.x + p.y * 0.42, p.y);
    float column = floor(p.x / cell);
    float seed = hash(vec2(column, cell));
    float period = 520.0 + 420.0 * seed;
    float y = p.y - time * speed * (0.8 + 0.4 * seed) + seed * 4000.0;
    float row = floor(y / period);
    float along = fract(y / period) * period;
    float r = hash(vec2(column, row + cell));
    float at = (r * 0.7 + 0.15) * cell;
    float body = smoothstep(0.0, len * 0.6, along) * (1.0 - smoothstep(len * 0.9, len, along));
    return body * (1.0 - smoothstep(width * 0.5, width * 0.5 + 0.8, abs(fract(p.x / cell) * cell - at))) * step(0.35, r);
}

float flakes(vec2 p, float cell, float speed, float size, float seed) {
    p += vec2(sin(time * 0.5 + p.y * 0.008 + seed) * 16.0, -time * speed);
    vec2 id = floor(p / cell);
    vec2 f = fract(p / cell) - 0.5;
    float h = hash(id + seed);
    vec2 at = (vec2(hash(id + seed + 7.0), hash(id + seed + 13.0)) - 0.5) * 0.7;
    float radius = size * (0.6 + 0.8 * h);
    return (1.0 - smoothstep(radius - 0.6, radius + 0.6, length(f - at) * cell)) * step(0.35, h);
}

float banks(vec2 p) {
    vec2 q = p * vec2(0.0024, 0.0115) + vec2(time * 0.006, 0.0);
    return noise(q) * 0.55 + noise(q * vec2(2.1, 2.3) + 4.0) * 0.30 + noise(q * vec2(4.3, 4.9) + 9.0) * 0.15;
}

vec3 outside(vec2 p, vec3 d, float sky) {
    float day = 1.0 - smoothstep(0.0, 0.5, night);
    float dark = smoothstep(0.5, 1.0, night);
    float t = d.r, g = d.g;
    t = mix(t, t * 0.93 + 0.10, day);
    t = mix(t, t * 0.62 - 0.02, dark);
    float clear = 1.0 - smoothstep(0.35, 0.9, cloud);
    float n = banks(p);

    vec2 orb = p - vec2(398.0, 150.0);
    float disc = length(orb);
    float veil = 1.0 - 0.75 * smoothstep(0.50, 0.62, n) * smoothstep(0.1, 0.5, cloud);
    float edge = 1.0 - smoothstep(60.5, 62.0, disc);
    float halo = exp(-max(disc - 55.0, 0.0) / 95.0);
    float sun = day * clear;
    float moonLit = (1.0 - day) * clear;
    float phase = moon * 2.0 - 1.0;
    float full = 1.0 - abs(phase);
    float lit = mix(smoothstep(-1.5, 1.5, (phase < 0.0 ? orb.x : -orb.x) - sqrt(max(0.0, 61.0 * 61.0 - orb.y * orb.y)) * (1.0 - 2.0 * full)), 1.0, smoothstep(0.93, 0.98, full));

    vec3 c0 = mix(ambient(t), glow(t), g);
    if (sky > 0.0) {
        float low = smoothstep(330.0, 60.0, p.y);
        c0 = mix(c0, ambient(mix(0.80, 0.42, dark) - 0.20 * low + 0.24 * (n - 0.5)), sky * smoothstep(0.25, 1.0, cloud) * 0.80);
        float fluffy = smoothstep(0.52, 0.60, n) * smoothstep(0.05, 0.35, cloud) * (1.0 - smoothstep(0.6, 1.0, cloud));
        c0 = mix(c0, ambient(mix(0.92, 0.46, dark)), sky * fluffy * 0.55);
        vec2 cell = floor(p / 34.0);
        vec2 star = (cell + 0.2 + 0.6 * vec2(hash(cell), hash(cell + 31.0))) * 34.0;
        float h = hash(cell + 77.0);
        float twinkle = 0.7 + 0.3 * sin(time * (0.8 + h * 2.0) + h * 40.0);
        c0 = mix(c0, ambient(1.0), sky * dark * clear * step(0.62, h) * twinkle * (1.0 - smoothstep(0.5 + h * 0.7, 1.5 + h * 0.7, length(p - star))) * smoothstep(430.0, 220.0, p.y));
        c0 = mix(c0, glow(0.86), sky * sun * halo * 0.42);
        c0 = mix(c0, ambient(0.85), sky * moonLit * halo * 0.20 * full);
        c0 = mix(c0, glow(0.96), sky * sun * edge * veil);
        c0 = mix(c0, mix(ambient(0.96), glow(0.98), 0.25), sky * moonLit * edge * lit * veil * 0.92);
    } else {
c0 = mix(c0, ambient(min(0.92, t + 0.17 + 0.10 * smoothstep(0.30, 0.60, d.r))), snow * 0.9);
    }
    float mist = fog * (0.50 + 0.42 * smoothstep(180.0, 520.0, p.y)) * (0.78 + 0.44 * (n - 0.5) * 2.0);
    mist *= mix(1.0, 0.72, smoothstep(0.30, 0.12, d.r));
    c0 = mix(c0, ambient(mix(0.80, 0.40, dark)), clamp(mist, 0.0, 0.94));
    float behind = 1.0 - smoothstep(0.35, 1.0, length((p - vec2(1230.0, 320.0)) / vec2(430.0, 330.0)));
    c0 = mix(c0, ambient(0.26), behind * mix(0.30 + 0.14 * max(snow, fog), 0.12, dark));
    c0 = mix(c0, ambient(1.0), flash * (0.30 + 0.35 * sky));
    return c0;
}

vec3 cover(vec2 uv) {
    vec3 none = shade(vec3(0.42 + 0.18 * uv.y, smoothstep(0.31, 0.30, distance(uv, vec2(0.5, 0.46))) * 0.9, 0.1));
    vec3 now = mix(none, textureLod(art, uv, clamp(log2(max(fwidth(uv.x), 1e-6) * float(textureSize(art, 0).x)), 0.0, 6.0)).rgb, hasArt);
    vec3 before = mix(none, texture(oldArt, uv).rgb, hasOldArt);
    return mix(before, now, artMix);
}

vec3 printed(vec3 c, float amount) {
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    return mix(c, mix(ambient(l * 0.95), c, 0.5), amount);
}

void main() {
    vec2 p = qt_TexCoord0 * vec2(1920.0, 1080.0);
    vec2 uv = qt_TexCoord0;
    vec3 m = texture(mask, uv).rgb;

    float lake = smoothstep(506.0, 540.0, p.y) * step(p.y, 640.0) * m.r;
    vec2 wob = uv + vec2(sin(p.y * 0.55 + time * 1.3) * 0.0016 * lake * noise(vec2(p.x * 0.01, p.y * 0.1 + time * 0.3)), 0.0);
    vec3 d = texture(room, m.g < 0.01 && texture(mask, wob).r > 0.99 ? wob : uv).rgb;
    float globe = m.g * (1.0 - m.r);
    d.r += globe * lamp * 0.07;
    d.g = clamp(d.g * (1.0 + lamp * 0.10), 0.0, 1.0);
    vec3 col = shade(d);

    if (m.r > 0.0) {
        vec3 view = outside(p, d, step(0.5, m.g));
        float ink = mix(0.98, 0.72, smoothstep(0.5, 1.0, night));
        if (rain > 0.0) {
            float drops = streaks(p, 46.0, 820.0, 78.0, 1.1) * 0.34 + streaks(p + 300.0, 74.0, 1120.0, 130.0, 1.7) * 0.30;
            if (rain > 1.0)
                drops += streaks(p + 111.0, 38.0, 1300.0, 150.0, 1.3) * 0.34 * (rain - 1.0);
            view = mix(view, ambient(ink), clamp(drops, 0.0, 0.6) * min(rain, 1.0));
        }
        if (snow > 0.0) {
            float fall = flakes(p, 34.0, 34.0, 1.5, 1.0) * 0.55 + flakes(p, 62.0, 56.0, 2.6, 5.0) * 0.75 + flakes(p, 120.0, 92.0, 4.4, 9.0) * 0.85;
            view = mix(view, ambient(min(1.0, ink + 0.1)), clamp(fall, 0.0, 0.92) * snow);
            float drift = 584.0 - 13.0 * noise(vec2(p.x * 0.012, 2.0)) - 5.0 * noise(vec2(p.x * 0.05, 8.0));
            view = mix(view, ambient(ink), smoothstep(drift - 1.0, drift + 1.0, p.y) * snow);
        }
        col = mix(col, view, m.r);
    }

    if (m.b > 0.0) {
        vec3 q = SLEEVE * vec3(p, 1.0);
        vec2 s = q.xy / q.z;
        vec3 c = printed(cover(clamp(s, 0.001, 0.999)), 0.30);
        float edge = min(min(s.x, 1.0 - s.x), min(s.y, 1.0 - s.y));
        c *= mix(0.72, 0.98, smoothstep(1.05, 0.0, s.y));
        c = mix(c, glow(0.80), 0.20 * smoothstep(0.62, 0.0, distance(s, vec2(0.62, -0.05))));
        c = mix(c, ambient(0.85), 0.35 * (1.0 - smoothstep(0.002, 0.007, edge)));
        c += (1.0 - smoothstep(0.0, 0.010, abs(s.x - 0.022))) * 0.035;
        col = mix(col, c, m.b);
    }

    vec3 q = RECORD * vec3(p, 1.0);
    vec2 r = q.xy / q.z;
    float dist = length(r);
    float px = fwidth(dist);
    if (dist < RADIUS + 0.3) {
        float ang = atan(r.y, r.x);
        float turned = ang + spin;
        float rings = noise(vec2(dist * 9.0, 3.0)) * 0.6 + noise(vec2(dist * 27.0, 9.0)) * 0.4;
        rings = mix(0.5, rings, clamp(0.12 / px, 0.0, 1.0));
        float wobble = noise(vec2(cos(turned), sin(turned)) * 2.2 + dist * 0.12);
        float t = 0.055 + 0.05 * rings;
        float warm = pow(max(0.0, cos(ang - 0.62)), 26.0) + 0.55 * pow(max(0.0, cos(ang - 0.30)), 90.0);
        float warm2 = pow(max(0.0, cos(ang - 0.62 - 3.14159)), 34.0) * 0.55;
        float cool = pow(max(0.0, cos(ang - 2.05)), 20.0) + 0.6 * pow(max(0.0, cos(ang - 2.05 + 3.14159)), 24.0);
        float body = smoothstep(5.4, 7.0, dist) * (0.62 + 0.5 * rings) * (0.75 + 0.5 * wobble);
        vec3 v = ambient(t + 0.30 * cool * body);
        v = mix(v, glow(0.42 + 0.30 * rings), clamp((warm + warm2) * body, 0.0, 1.0) * 0.78);
        for (int i = 0; i < 4; i++) {
            float gap = 7.6 + float(i) * 1.95;
            v = mix(v, ambient(0.035), 0.75 * (1.0 - smoothstep(0.05, 0.05 + px, abs(dist - gap))));
        }
        v = mix(v, ambient(0.42), 0.6 * (1.0 - smoothstep(0.05, 0.05 + px, abs(dist - RADIUS + 0.12))));

        float c = cos(spin), s = sin(spin);
        vec2 l = mat2(c, s, -s, c) * r;
        vec3 label = printed(cover(vec2(l.x, -l.y) / 10.4 + 0.5), 0.22) * 0.94;
        label = mix(label, glow(0.85), 0.10 * smoothstep(0.0, 5.0, r.x));
        label = mix(label, ambient(0.06), 1.0 - smoothstep(0.30, 0.30 + px, dist));
        label = mix(ambient(0.88), label, smoothstep(0.17, 0.17 + px, dist));
        v = mix(v, ambient(0.04), 1.0 - smoothstep(5.25, 5.25 + px, dist));
        v = mix(v, label, 1.0 - smoothstep(5.05, 5.05 + px, dist));
        col = mix(col, v, 1.0 - smoothstep(RADIUS - px, RADIUS, dist));
    }

    vec2 st = p - MUG;
    if (st.y < 4.0 && st.y > -170.0 && abs(st.x) < 60.0) {
        float up = -st.y / 170.0;
        for (int i = 0; i < 2; i++) {
            float f = float(i);
            float x = (f * 20.0 - 10.0) + sin(st.y * 0.050 + time * 1.1 + f * 2.4) * (3.0 + 15.0 * up) + sin(st.y * 0.021 + time * 0.6 + f) * 9.0 * up;
            float w = mix(2.2, 5.5, up) * (0.6 + 0.6 * noise(vec2(st.y * 0.03 + time * 0.8, f * 7.0)));
            float wisp = (1.0 - smoothstep(w * 0.5, w * 0.5 + 1.2, abs(st.x - x))) * smoothstep(0.0, 0.10, up) * (1.0 - smoothstep(0.35, 0.95, up));
            col = mix(col, mix(ambient(0.95), glow(0.95), 0.35), wisp * 0.42);
        }
    }

    float grain = hash(floor(p * 1.3333) + 0.5) - 0.5;
    col += grain * 0.022;
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}
