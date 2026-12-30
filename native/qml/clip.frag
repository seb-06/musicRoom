#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 size;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 at = abs((qt_TexCoord0 - 0.5) * size) - size * 0.5 + radius;
    float edge = length(max(at, 0.0)) + min(max(at.x, at.y), 0.0) - radius;
    float soft = max(fwidth(edge), 0.0001);
    fragColor = texture(source, qt_TexCoord0) * (1.0 - smoothstep(-soft * 0.5, soft * 0.5, edge)) * qt_Opacity;
}
