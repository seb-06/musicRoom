#version 450
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float spin;
    float vinyl;
    vec4 a0; vec4 a1; vec4 a2; vec4 a3; vec4 a4;
    vec4 g0; vec4 g1; vec4 g2; vec4 g3; vec4 g4;
    vec4 w0; vec4 w1; vec4 w2; vec4 w3; vec4 w4;
};
layout(binding = 1) uniform sampler2D cover;

const float RADIUS = 15.2;
const float drawn = 0.0;
#include "ramps.glsl"
#include "noise.glsl"
#include "print.glsl"

vec4 art(vec2 uv, float lod) { return textureLod(cover, uv, lod); }

#include "record.glsl"

void main() {
    vec2 r = (qt_TexCoord0 - 0.5) * vec2(2.0, -2.0) * (RADIUS + 0.3);
    float dist = length(r), px = fwidth(dist);
    float inside = 1.0 - smoothstep(RADIUS - px, RADIUS, dist);
    fragColor = vec4(record(r, dist, px), 1.0) * inside * qt_Opacity;
}
