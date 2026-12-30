#version 450
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 reach;
    vec4 edge;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 face = texture(source, qt_TexCoord0);
    float side = face.a;
    for (int i = 1; i <= 10; i++) {
        vec2 at = qt_TexCoord0 - reach * float(i) / 10.0;
        if (at.x >= 0.0 && at.y >= 0.0)
            side = max(side, texture(source, at).a);
    }
    fragColor = (face + vec4(edge.rgb, 1.0) * (side - face.a)) * qt_Opacity;
}
