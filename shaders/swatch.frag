#version 450
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float outside;
    float night;
    vec4 a0; vec4 a1; vec4 a2; vec4 a3; vec4 a4;
    vec4 g0; vec4 g1; vec4 g2; vec4 g3; vec4 g4;
    vec4 w0; vec4 w1; vec4 w2; vec4 w3; vec4 w4;
};
layout(binding = 1) uniform sampler2D picture;

#include "ramps.glsl"

void main() {
    vec4 s = texture(picture, qt_TexCoord0);
    vec3 d = s.rgb / max(s.a, 0.004);
    vec3 c = shade(d);
    if (outside > 0.5) {
        c = mix(ambient(d.r), glow(d.r), d.g);
        c = mix(c, glow(min(0.92, d.r + 0.42)), smoothstep(1.02 - d.b, 1.12 - d.b, night) * step(0.02, d.b) * 0.9);
    }
    fragColor = vec4(c, 1.0) * s.a * qt_Opacity;
}
