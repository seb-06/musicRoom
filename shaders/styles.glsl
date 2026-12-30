const vec3 INK = vec3(0.055, 0.045, 0.060);

float middle, spread;

vec3 sharp(vec2 uv) { return textureLod(source, clamp(uv, 0.002, 0.998), 0.0).rgb; }
vec3 soft(vec2 uv) { return textureLod(brushed, clamp(uv, 0.002, 0.998), 0.0).rgb; }

vec3 lab(vec3 c) {
    c = pow(c, vec3(2.2));
    vec3 l = pow(vec3(dot(c, vec3(0.4122, 0.5363, 0.0515)), dot(c, vec3(0.2119, 0.6807, 0.1074)), dot(c, vec3(0.0883, 0.2817, 0.6300))), vec3(1.0 / 3.0));
    return vec3(dot(l, vec3(0.2105, 0.7936, -0.0041)), dot(l, vec3(1.9780, -2.4286, 0.4506)), dot(l, vec3(0.0259, 0.7828, -0.8087)));
}

vec3 unlab(vec3 c) {
    vec3 l = vec3(c.x + 0.3963 * c.y + 0.2158 * c.z, c.x - 0.1056 * c.y - 0.0639 * c.z, c.x - 0.0895 * c.y - 1.2915 * c.z);
    l = l * l * l;
    vec3 o = vec3(dot(l, vec3(4.0767, -3.3077, 0.2310)), dot(l, vec3(-1.2684, 2.6098, -0.3413)), dot(l, vec3(-0.0042, -0.7034, 1.7076)));
    return pow(clamp(o, 0.0, 1.0), vec3(1.0 / 2.2));
}

void measure() {
    float sum = 0.0, square = 0.0;
    for (int i = 0; i < 64; i++) {
        float l = lab(texelFetch(mark, ivec2(i % 8, i / 8), 0).rgb).x;
        sum += l;
        square += l * l;
    }
    middle = sum / 64.0;
    spread = max(0.07, sqrt(max(0.0, square / 64.0 - middle * middle)));
}

float fine(vec3 s, vec3 c, float least, float most) {
    vec3 d = s - c;
    return smoothstep(least, most, max(abs(grey(d)), 0.55 * length(d)));
}

float steps(float v, float hard) {
    float low = floor(v);
    return low + smoothstep(0.5 - hard, 0.5 + hard, v - low);
}

vec3 painted(vec2 uv) {
    vec3 c = soft(uv), s = sharp(uv);
    c = mix(c, s, fine(s, c, 0.07, 0.19));
    float l = grey(c);
    float to = pow(steps(pow(l, 0.72) * 6.0, 0.14) / 6.0, 1.0 / 0.72);
    vec3 even = c * mix(1.0, (to + 0.012) / (l + 0.012), 0.72);
    return clamp(mix(vec3(grey(even)), even, 1.10), 0.0, 1.0);
}

float graded(float l) {
    vec4 at = middle + spread * vec4(-1.05, -0.35, 0.35, 1.05);
    float w = clamp(fwidth(l) * 0.7, 0.003, 0.05);
    return dot(smoothstep(at - w, at + w, vec4(l)), vec4(1.0));
}

float toned(float n, float l) {
    float far = smoothstep(2.0, 2.3, abs(l - middle) / spread);
    return clamp(mix(middle + spread * (n - 2.0) * 0.80, steps(l * 9.0, 0.10) / 9.0, far), 0.09, 0.97);
}

vec3 even(vec3 o) {
    float much = length(o.yz);
    o.yz *= mix(1.0, (steps(much / 0.05, 0.12) * 0.05 + 0.004) / (much + 0.004), 0.85);
    return o;
}

vec3 paper(vec2 uv) {
    vec3 s = sharp(uv), b = soft(uv);
    float kept = fine(s, b, 0.12, 0.24);
    vec3 o = even(lab(mix(b, s, kept)));
    float n = graded(o.x), shadow = 0.0, lit = 0.0;
    for (int i = 1; i <= 4; i++) {
        vec2 way = vec2(0.9, -1.9) * float(i) / 640.0;
        shadow = max(shadow, clamp(graded(lab(soft(uv + way)).x) - n, 0.0, 1.0) * (1.15 - 0.22 * float(i)));
    }
    lit = clamp(n - graded(lab(soft(uv + vec2(0.7, -1.4) / 640.0)).x), 0.0, 1.0);
    o.x = toned(n, o.x);
    vec3 c = unlab(o);
    c *= 1.0 - 0.42 * shadow * (1.0 - kept);
    return mix(c, vec3(1.0), 0.16 * lit * (1.0 - kept));
}

float drawnLines(vec2 uv, float wide, float much, float dark) {
    float a = 0.0, b = 0.0, wa = 0.0, wb = 0.0;
    for (int y = -5; y <= 5; y++) {
        for (int x = -5; x <= 5; x++) {
            vec2 v = vec2(float(x), float(y));
            vec3 s = sharp(uv + v * wide / 640.0), c = soft(uv + v * wide / 640.0);
            float g = grey(mix(c, s, fine(s, c, 0.13, 0.25))), r = dot(v, v);
            float near = exp(-r / 3.0), far = exp(-r / 9.5);
            a += g * near;
            wa += near;
            b += g * far;
            wb += far;
        }
    }
    a /= wa;
    b /= wb;
    return smoothstep(dark - 0.04, dark + 0.04, a + much * (a - b));
}

vec3 comic(vec2 uv) {
    vec3 s = sharp(uv), b = soft(uv);
    float kept = fine(s, b, 0.13, 0.25);
    vec3 o = even(lab(mix(b, s, kept)));
    o.x = min(0.97, toned(graded(o.x), o.x) + 0.05);
    o.yz *= 1.12;
    float dark = clamp((middle - 1.5 * spread) * 0.45, 0.02, 0.14);
    return mix(INK, unlab(o), drawnLines(uv, 0.85, 9.0, dark));
}

vec3 washed(vec2 uv) {
    vec2 at = uv + (vec2(noise(uv * 22.0 + 3.0), noise(uv * 22.0 + 17.0)) - 0.5) * 0.007;
    vec3 s = sharp(uv), b = soft(at), o = lab(b);
    o.x = mix(o.x, steps(o.x * 6.0, 0.16) / 6.0, 0.8);
    vec3 c = unlab(o);
    vec2 e = vec2(2.0 / 640.0, 0.0);
    float edge = clamp(length(vec2(length(soft(at + e) - soft(at - e)), length(soft(at + e.yx) - soft(at - e.yx)))) * 1.6, 0.0, 1.0);
    float pool = noise(uv * 5.0) * 0.6 + noise(uv * 13.0 + 7.0) * 0.4;
    c = mix(c, vec3(1.0), 0.18);
    c = clamp(c - (c - c * c) * ((pool - 0.5) * 1.1 + edge * 1.3), 0.0, 1.0);
    vec3 plain = soft(uv);
    return mix(c, mix(s, vec3(1.0), 0.08), fine(s, plain, 0.14, 0.27));
}

vec3 carved(vec2 uv) {
    vec3 s = sharp(uv), b = soft(uv), o = lab(b);
    float l = mix(o.x, 0.5 + (o.x - middle) / (3.4 * spread), 0.45);
    vec2 p = uv * 640.0;
    float bend = (noise(uv * 7.0) - 0.5) * 9.0 + (o.x - 0.5) * 7.0;
    float one = abs(fract((p.x * 0.42 + p.y * 0.91 + bend) / 7.6) - 0.5) * 2.0;
    float two = abs(fract((p.x * 0.91 - p.y * 0.42 + bend) / 7.6) - 0.5) * 2.0;
    float dark = 1.0 - l;
    float on = max(smoothstep(-0.16, 0.16, (dark - 0.18) * 1.18 - one), smoothstep(-0.16, 0.16, (dark - 0.50) * 1.6 - two));
    on = max(on, smoothstep(0.80, 0.88, dark)) * smoothstep(0.17, 0.25, dark);
    vec3 pale = unlab(vec3(mix(o.x, 0.90, 0.58), o.yz * 1.08)), deep = unlab(vec3(o.x * 0.34, o.yz * 0.7));
    return mix(mix(pale, deep, on), s, fine(s, b, 0.13, 0.25));
}

vec3 dotted(vec2 uv) {
    vec3 s = sharp(uv), b = soft(uv), o = lab(b);
    vec2 p = mat2(0.70710678, 0.70710678, -0.70710678, 0.70710678) * uv * 640.0 / 9.0 * 6.2831853;
    float mesh = 0.5 - 0.25 * (cos(p.x) + cos(p.y));
    float v = clamp((o.x - middle) / (spread * 1.25) + 2.0, 0.0, 4.0), low = min(floor(v), 3.0), at = smoothstep(0.12, 0.88, v - low);
    float on = at < 0.03 ? 0.0 : at > 0.97 ? 1.0 : smoothstep(-0.11, 0.11, at - mesh);
    o.x = clamp(middle + (low + on - 2.0) * spread * 1.22, 0.07, 0.97);
    o.yz *= 1.14;
    return mix(unlab(o), s, fine(s, b, 0.13, 0.25));
}

vec3 twotone(vec2 uv) {
    vec3 s = sharp(uv), b = soft(uv);
    float l = lab(mix(b, s, fine(s, b, 0.10, 0.22))).x;
    return vec3(clamp(0.5 + (toned(graded(l), l) - middle) / (3.0 * max(spread, 0.12)), 0.02, 0.98));
}

vec3 styled(vec2 uv) {
    int i = int(style + 0.5);
    if (i > 0 && i < 7)
        measure();
    return i == 0 ? painted(uv) : i == 1 ? paper(uv) : i == 2 ? comic(uv) : i == 3 ? washed(uv) : i == 4 ? carved(uv) : i == 5 ? dotted(uv) : i == 6 ? twotone(uv) : sharp(uv);
}
