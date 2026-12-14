#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    vec2 boxSize;
    vec2 offset;
    float radius;
    float spread;
    vec4 shadowColor;
};

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * itemSize - offset;
    vec2 halfBox = 0.5 * boxSize;
    float r = clamp(radius, 0.0, min(halfBox.x, halfBox.y));
    vec2 q = abs(p) - (halfBox - vec2(r));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    float t = max(d, 0.0) / max(spread, 1.0);
    float falloff = exp(-3.6 * t * t) * (1.0 - smoothstep(0.75, 1.0, t));
    float alpha = shadowColor.a * falloff * qt_Opacity;
    fragColor = vec4(shadowColor.rgb * alpha, alpha);
}
