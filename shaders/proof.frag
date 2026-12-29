#version 450
#extension GL_GOOGLE_include_directive : enable
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float drawn;
    vec4 area;
    vec4 a0; vec4 a1; vec4 a2; vec4 a3; vec4 a4;
    vec4 g0; vec4 g1; vec4 g2; vec4 g3; vec4 g4;
    vec4 w0; vec4 w1; vec4 w2; vec4 w3; vec4 w4;
};
layout(binding = 1) uniform sampler2D sheet;

#include "ramps.glsl"
#include "sheet.glsl"
#include "print.glsl"

void main() {
    vec2 at = (area.xy + qt_TexCoord0 * area.zw - SHEET.xy) / SHEET.zw;
    vec4 s = at == clamp(at, 0.0, 1.0) ? texture(sheet, at) : vec4(0.0);
    fragColor = vec4(settled(s.rgb / max(s.a, 0.004), drawn - 1.0), 1.0) * s.a * qt_Opacity;
}
