#version 450
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float style;
    float again;
};
layout(binding = 1) uniform sampler2D source;

const int R = 7;
const float ZETA = 0.29, ETA = 3.74;
const vec2 REACH[8] = vec2[8](vec2(1.0, 0.0), vec2(1.5, 1.2), vec2(1.4, 0.8), vec2(1.5, 0.0), vec2(1.2, 0.0), vec2(1.2, 0.0), vec2(1.5, 1.0), vec2(0.0));

void main() {
    vec2 uv = qt_TexCoord0, both = REACH[int(style + 0.5)];
    float reach = again > 0.5 ? both.y : both.x, keen = both.y > 0.0 ? 1500.0 : 8000.0;
    if (reach == 0.0) {
        fragColor = textureLod(source, uv, 0.0) * qt_Opacity;
        return;
    }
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
            vec3 c = textureLod(source, clamp(uv + vec2(float(x), float(y)) * reach / 640.0, 0.002, 0.998), 0.0).rgb;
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
        float w = 1.0 / (1.0 + pow(keen * (s.r + s.g + s.b), 4.0));
        sum += vec4(m, 1.0) * w;
    }
    fragColor = vec4(sum.rgb / sum.w, 1.0) * qt_Opacity;
}
