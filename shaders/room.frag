#version 450
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float spin;
    float lamp;
    float rain;
    float snow;
    float fog;
    float cloud;
    float night;
    float flash;
    float moon;
    float petals;
    float beacon;
    float sleeves;
    float crate;
    float steam;
    float vinyl;
    float grain;
    float breath;
    float quiet;
    vec2 orb;
    vec4 armFrame;
    vec4 petFrame;
    float pets;
    vec4 chest;
    vec4 ears;
    float flap;
    vec4 a0; vec4 a1; vec4 a2; vec4 a3; vec4 a4;
    vec4 g0; vec4 g1; vec4 g2; vec4 g3; vec4 g4;
    vec4 w0; vec4 w1; vec4 w2; vec4 w3; vec4 w4;
};
layout(binding = 1) uniform sampler2D room;
layout(binding = 2) uniform sampler2D mask;
layout(binding = 3) uniform sampler2D covers;
layout(binding = 4) uniform sampler2D arm;
layout(binding = 5) uniform sampler2D pet;
layout(binding = 6) uniform sampler2D ear;
layout(binding = 7) uniform sampler2D front;

#include "geometry.glsl"
#include "ramps.glsl"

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

float petal(vec2 p, float cell, float speed, float size, float seed) {
    p += vec2(time * speed * 0.45 + sin(time * 0.7 + p.y * 0.012 + seed) * 22.0, -time * speed);
    vec2 id = floor(p / cell);
    float h = hash(id + seed);
    vec2 f = (fract(p / cell) - 0.5 - (vec2(hash(id + seed + 7.0), hash(id + seed + 13.0)) - 0.5) * 0.7) * cell;
    float a = time * (0.8 + h) + h * 40.0;
    f = mat2(cos(a), sin(a), -sin(a), cos(a)) * f;
    f.y /= 0.35 + 0.5 * abs(sin(a * 0.7));
    return (1.0 - smoothstep(size - 0.7, size + 0.7, length(f))) * step(0.62, h);
}

float banks(vec2 p) {
    vec2 q = p * vec2(0.0024, 0.0115) + vec2(time * 0.006, 0.0);
    return noise(q) * 0.55 + noise(q * vec2(2.1, 2.3) + 4.0) * 0.30 + noise(q * vec2(4.3, 4.9) + 9.0) * 0.15;
}

vec3 outside(vec2 p, vec3 d, float sky) {
    float day = 1.0 - smoothstep(0.0, 0.5, night);
    float dark = smoothstep(0.5, 1.0, night);
    float t = d.r;
    t = mix(t, t * 0.93 + 0.10, day);
    t = mix(t, t * 0.62 - 0.02, dark);
    float clear = 1.0 - smoothstep(0.35, 0.9, cloud);
    float n = banks(p);
    float behind = quiet * (1.0 - smoothstep(0.45, 1.0, length((p - vec2(1290.0, 330.0)) / vec2(430.0, 340.0))));

    vec3 c = mix(ambient(t), glow(t), d.g);
    if (sky > 0.0) {
        vec2 off = p - orb;
        float disc = length(off);
        float veil = 1.0 - 0.75 * smoothstep(0.50, 0.62, n) * smoothstep(0.1, 0.5, cloud);
        float edge = 1.0 - smoothstep(56.5, 58.0, disc);
        float halo = exp(-max(disc - 50.0, 0.0) / 95.0);
        float sun = day * clear;
        float moonlit = (1.0 - day) * clear;
        float full = 1.0 - abs(moon * 2.0 - 1.0);
        float lit = mix(smoothstep(-1.5, 1.5, (moon < 0.5 ? off.x : -off.x) - sqrt(max(0.0, 57.0 * 57.0 - off.y * off.y)) * (1.0 - 2.0 * full)), 1.0, smoothstep(0.93, 0.98, full));

        float low = smoothstep(330.0, 60.0, p.y);
        c = mix(c, ambient(mix(0.80, 0.42, dark) - 0.20 * low + 0.24 * (n - 0.5)), sky * smoothstep(0.25, 1.0, cloud) * 0.80);
        float fluffy = smoothstep(0.52, 0.60, n) * smoothstep(0.05, 0.35, cloud) * (1.0 - smoothstep(0.6, 1.0, cloud));
        c = mix(c, ambient(mix(0.92, 0.46, dark)), sky * fluffy * 0.55);
        vec2 cell = floor(p / 34.0);
        vec2 star = (cell + 0.2 + 0.6 * vec2(hash(cell), hash(cell + 31.0))) * 34.0;
        float h = hash(cell + 77.0);
        float twinkle = 0.7 + 0.3 * sin(time * (0.8 + h * 2.0) + h * 40.0);
        c = mix(c, ambient(1.0), sky * dark * clear * (1.0 - 0.9 * behind) * step(0.62, h) * twinkle * (1.0 - smoothstep(0.5 + h * 0.7, 1.5 + h * 0.7, length(p - star))) * smoothstep(430.0, 220.0, p.y));
        c = mix(c, glow(0.86), sky * sun * halo * 0.42);
        c = mix(c, ambient(0.85), sky * moonlit * halo * 0.20 * full);
        c = mix(c, glow(0.96), sky * sun * edge * veil);
        c = mix(c, mix(ambient(0.96), glow(0.98), 0.25), sky * moonlit * edge * lit * veil * 0.92);
    }
    c = mix(c, ambient(min(0.92, t + 0.17 + 0.10 * smoothstep(0.30, 0.60, d.r))), snow * 0.9 * (1.0 - sky));
    float on = smoothstep(1.02 - d.b, 1.12 - d.b, night) * smoothstep(0.02, 0.10, d.b) * (1.0 - 0.72 * behind);
    c = mix(c, glow(min(0.92, d.r + 0.42)), on * 0.9);

    float mist = fog * (0.50 + 0.42 * smoothstep(180.0, 520.0, p.y)) * (0.78 + 0.44 * (n - 0.5) * 2.0);
    mist *= mix(1.0, 0.72, smoothstep(0.30, 0.12, d.r)) * (1.0 - 0.45 * on);
    c = mix(c, ambient(mix(0.80, 0.40, dark)), clamp(mist, 0.0, 0.94));

    if (beacon > 0.0 && dark > 0.0) {
        vec2 b = p - BEACON;
        float turn = cos(time * 0.42 + (b.x < 0.0 ? 0.0 : 3.14159));
        float reach = pow(max(0.0, turn), 10.0);
        float beam = exp(-abs(b.y) / (5.0 + 0.075 * abs(b.x))) * exp(-abs(b.x) / 620.0) * reach;
        float bloom = exp(-length(b) / 26.0) * (0.45 + 0.55 * reach);
        c = mix(c, glow(0.92), dark * beacon * clamp(beam * 0.42 + bloom * 0.8, 0.0, 1.0));
    }
    c = mix(c, ambient(0.26), behind * mix(0.30 + 0.14 * max(snow, fog), 0.12, dark));
    return mix(c, ambient(1.0), flash * (0.30 + 0.35 * sky));
}

vec3 weather(vec2 p, vec3 view) {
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
        float drift = 598.0 - 13.0 * noise(vec2(p.x * 0.012, 2.0)) - 5.0 * noise(vec2(p.x * 0.05, 8.0));
        view = mix(view, ambient(ink), smoothstep(drift - 1.0, drift + 1.0, p.y) * snow);
    }
    if (petals > 0.0) {
        float blossom = petal(p, 210.0, 34.0, 4.6, 3.0) * 0.9 + petal(p + 90.0, 150.0, 25.0, 3.2, 8.0) * 0.7;
        view = mix(view, mix(ambient(0.9), glow(0.88), 0.6), clamp(blossom, 0.0, 0.9) * petals * mix(1.0, 0.6, smoothstep(0.5, 1.0, night)));
    }
    return view;
}

vec4 cell(int i, vec2 uv, float lod) {
    vec2 at = vec2(float(i % 4), float(i / 4)) + mix(vec2(0.003), vec2(0.997), clamp(uv, 0.0, 1.0));
    return textureLod(covers, at / vec2(4.0, 3.0), lod);
}

vec3 printed(vec3 c, float amount) {
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    return mix(c, mix(ambient(l * 0.95), c, 0.5), amount);
}

vec3 paper(int i, vec2 uv, vec3 plain, float lod) {
    vec4 s = cell(i, uv, lod);
    vec3 c = s.rgb / max(s.a, 0.004);
    return mix(plain, printed(c, 0.30), s.a);
}

vec3 blank(vec2 uv) {
    return shade(vec3(0.42 + 0.18 * uv.y, smoothstep(0.31, 0.30, distance(uv, vec2(0.5, 0.46))) * 0.9, 0.1));
}

vec2 on(mat3 plane, vec2 p) {
    vec3 q = plane * vec3(p, 1.0);
    return q.xy / q.z;
}

float within(vec2 uv) {
    vec2 px = fwidth(uv);
    vec2 a = clamp(uv / px + 0.5, 0.0, 1.0) * clamp((1.0 - uv) / px + 0.5, 0.0, 1.0);
    return a.x * a.y;
}

vec3 cover(vec2 p, vec3 d) {
    vec3 plain = mix(ambient(d.r), glow(d.r), d.g);
    vec3 c = plain;
    if (crate > 0.0 && p.x < 520.0 && p.y > 600.0) {
        float hit = 0.0;
        for (int i = 7; i >= 0; i--) {
            vec2 uv = on(CRATE[i], p);
            float w = within(uv);
            if (w > 0.0) {
                vec3 art = paper(4 + i, uv, plain, 0.0);
                art = mix(art, glow(0.80), 0.10 * smoothstep(0.35, 0.0, uv.y));
                c = hit > 0.0 ? mix(c, art, w) : art;
                hit = max(hit, w);
            }
        }
        if (hit > 0.5)
            return c * (1.0 - 0.86 * d.b);
    }
    for (int i = 2; i >= 0; i--) {
        if (float(i) >= sleeves)
            continue;
        vec2 uv = on(SLEEVES[i], p);
        float w = within(uv);
        if (w > 0.0) {
            vec3 art = paper(i, uv, i == 0 ? blank(uv) : plain, 0.0);
            float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
            art *= mix(0.72, 0.98, smoothstep(1.05, 0.0, uv.y));
            art = mix(art, glow(0.80), (i == 0 ? 0.20 : 0.10) * smoothstep(0.62, 0.0, distance(uv, vec2(0.62, -0.05))));
            art = mix(art, ambient(0.85), 0.30 * (1.0 - smoothstep(0.002, 0.007, edge)));
            art += (1.0 - smoothstep(0.0, 0.010, abs(uv.x - 0.022))) * 0.035;
            c = mix(c, art, w);
        }
    }
    return c * (1.0 - 0.80 * d.b);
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
        v = printed(mix(blank(vec2(l.x, -l.y) / (2.0 * RADIUS) + 0.5), cell(0, vec2(l.x, -l.y) / (2.0 * RADIUS) + 0.5, 0.0).rgb, cell(0, vec2(0.5), 0.0).a), 0.25);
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
        vec4 art = cell(0, uv, 1.0);
        vec3 label = mix(blank(uv), printed(art.rgb / max(art.a, 0.004), 0.22), art.a) * 0.94;
        label = mix(label, glow(0.85), 0.10 * smoothstep(0.0, 5.0, r.x));
        v = mix(v, ambient(0.04), 1.0 - smoothstep(5.25, 5.25 + px, dist));
        v = mix(v, label, 1.0 - smoothstep(5.05, 5.05 + px, dist));
    }
    v = mix(v, ambient(0.06), 1.0 - smoothstep(0.30, 0.30 + px, dist));
    return mix(ambient(0.88), v, smoothstep(0.17, 0.17 + px, dist));
}

vec3 lay(vec3 under, vec4 s) {
    return s.a < 0.003 ? under : mix(under, shade(s.rgb / s.a), s.a);
}

vec2 breathe(vec2 p, float much) {
    return vec2(p.x, p.y > chest.z ? p.y : chest.z - (chest.z - p.y) / (1.0 + breath * much));
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = uv * vec2(1920.0, 1080.0);
    vec3 m = texture(mask, uv).rgb;

    vec2 at = uv;
    if (m.r > 0.99 && m.b > 0.99) {
        vec2 wob = uv + vec2(sin(p.y * 0.55 + time * 1.3) * 0.0016 * noise(vec2(p.x * 0.01, p.y * 0.1 + time * 0.3)), 0.0);
        vec3 there = texture(mask, wob).rgb;
        at = there.r > 0.99 && there.b > 0.99 ? wob : uv;
    }
    vec3 d = texture(room, at).rgb;
    float globe = m.g * (1.0 - m.r);
    float vignette = 1.0 - 0.20 * clamp(length((uv - 0.5) * vec2(1.25, 1.1)) * 1.55 - 0.45, 0.0, 1.0);
    d.r = d.r * vignette + globe * lamp * 0.07;
    d.g = clamp(d.g * (1.0 + lamp * 0.10), 0.0, 1.0);
    vec3 col = shade(d);
    if (m.r > 0.0)
        col = mix(col, weather(p, outside(p, d, m.g)), m.r);
    float sheet = m.b * (1.0 - m.r);
    if (sheet > 0.0)
        col = mix(col, cover(p, d), sheet);

    vec2 r = on(RECORD, p);
    float dist = length(r), px = fwidth(dist);
    if (dist < RADIUS + 0.3)
        col = mix(col, record(r, dist, px), 1.0 - smoothstep(RADIUS - px, RADIUS, dist));

    vec2 q = (p - armFrame.xy) / armFrame.zw;
    if (armFrame.z > 0.0 && q == clamp(q, 0.0, 1.0))
        col = lay(col, texture(arm, q));

    q = (p - petFrame.xy) / petFrame.zw;
    bool low = q == clamp(q, 0.0, 1.0);
    if (pets > 0.0 && low) {
        vec2 there = breathe(p, mix(chest.w, 1.0, smoothstep(1.0, 0.15, abs(p.x - chest.x) / chest.y)));
        col = lay(col, texture(pet, (there - petFrame.xy) / petFrame.zw));
        if (ears.w > 0.0) {
            vec2 e = breathe(p, chest.w) - ears.xy;
            float a = mix(ears.z, flap, smoothstep(0.0, 1.0, length(e) / ears.w));
            e = mat2(cos(a), -sin(a), sin(a), cos(a)) * e;
            col = lay(col, texture(ear, (ears.xy + e - petFrame.xy) / petFrame.zw));
        }
    }

    if (low)
        col = lay(col, texture(front, q));

    vec2 st = p - MUG;
    if (steam > 0.0 && st.y < 6.0 && st.y > -230.0 && abs(st.x) < 90.0) {
        float up = -st.y / 230.0;
        for (int i = 0; i < 2; i++) {
            float f = float(i);
            float x = (f * 30.0 - 15.0) + sin(st.y * 0.036 + time * 1.1 + f * 2.4) * (4.0 + 21.0 * up) + sin(st.y * 0.015 + time * 0.6 + f) * 13.0 * up;
            float w = mix(3.2, 8.0, up) * (0.6 + 0.6 * noise(vec2(st.y * 0.022 + time * 0.8, f * 7.0)));
            float wisp = (1.0 - smoothstep(w * 0.5, w * 0.5 + 1.4, abs(st.x - x))) * smoothstep(0.0, 0.10, up) * (1.0 - smoothstep(0.35, 0.95, up));
            col = mix(col, mix(ambient(0.95), glow(0.95), 0.35), wisp * 0.36 * steam);
        }
    }

    col += (hash(floor(p * 1.3333) + 0.5) - 0.5) * 0.022 * grain;
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}
