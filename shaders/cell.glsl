vec4 cell(int i, vec2 uv, float lod) {
    vec2 at = vec2(float(i % 4), float(i / 4)) + mix(vec2(0.003), vec2(0.997), clamp(uv, 0.0, 1.0));
    return textureLod(covers, at / vec2(4.0, 3.0), lod);
}
