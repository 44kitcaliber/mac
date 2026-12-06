#version 440

// Tray icon in one ink colour (TrayMonoIcon.qml, after WacOS's menu-bar filter).
// Luminance moves into alpha when the icon has detail (lmax - lmin > 0.25).

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec4  ink;
    float darkBar;  // 1 = light ink on a dark bar
    float lmin;
    float lmax;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 tex = texture(source, qt_TexCoord0);
    float a = tex.a;
    if (a <= 0.004) {
        fragColor = vec4(0.0);
        return;
    }
    float oa = a;
    if (lmax - lmin > 0.25) {
        vec3 rgb = clamp(tex.rgb / a, 0.0, 1.0);
        float l = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
        float t = clamp((l - lmin) / (lmax - lmin), 0.0, 1.0);
        oa = a * (darkBar > 0.5 ? 0.30 + 0.70 * t : 1.0 - 0.70 * t);
    }
    oa *= darkBar > 0.5 ? 0.96 : 0.88;
    fragColor = vec4(ink.rgb * oa, oa) * qt_Opacity;
}
