#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec4  tintColor;
    float darkTheme;  // 1 = dark, 0 = light
    float pressed;    // 1 = pressed
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 tex = texture(source, qt_TexCoord0);
    float a = tex.a;
    if (a < 0.004) {
        fragColor = vec4(0.0);
        return;
    }

    vec3 rgb = clamp(tex.rgb / max(a, 0.001), 0.0, 1.0);
    float lum = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 ac = clamp(tintColor.rgb, 0.0, 1.0);
    float acLuma = dot(ac, vec3(0.2126, 0.7152, 0.0722));
    vec3 acSoft = mix(vec3(acLuma), ac, 0.78);
    vec3 acDarkGlyph = mix(vec3(acLuma), ac, 0.82);
    float vy = clamp(qt_TexCoord0.y, 0.0, 1.0);

    vec3 outRgb;
    float outA = a;
    if (darkTheme > 0.5) {
        // Dark tinted: dark glass plate with muted accent glyph and soft rim.
        float glyph = smoothstep(0.24, 0.74, lum) * smoothstep(0.42, 0.80, a);
        float rim = smoothstep(0.30, 0.82, lum) * (1.0 - glyph);

        vec3 plateTop = mix(vec3(0.08, 0.09, 0.13), acSoft, 0.22);
        vec3 plateBot = mix(vec3(0.03, 0.04, 0.06), acSoft, 0.09);
        vec3 plateCol = mix(plateTop, plateBot, vy) * mix(0.86, 1.18, clamp(lum * 3.0, 0.0, 1.0));

        float lift = max(0.0, 0.48 - acLuma) * 0.45;
        vec3 gBase = mix(acDarkGlyph, vec3(0.88, 0.90, 0.96), lift);
        vec3 glyphCol = gBase * mix(0.88, 0.56, vy) * mix(0.68, 1.02, lum);

        vec3 rimCol = mix(plateCol, mix(acSoft, vec3(0.85, 0.88, 0.95), 0.25), 0.52);

        outRgb = mix(plateCol, rimCol, rim);
        outRgb = mix(outRgb, glyphCol, glyph);
        outA = clamp(mix(min(a * 1.16, 0.78), clamp(a * 1.15, 0.0, 1.0), glyph), 0.0, 1.0);
    } else {
        // Light tinted: translucent colored plate with white glyph and light rim.
        float glyph = smoothstep(0.32, 0.70, a) * smoothstep(0.72, 0.96, lum);
        float rim = smoothstep(0.22, 0.55, a) * smoothstep(0.78, 0.98, lum) * (1.0 - glyph);

        vec3 plateTop = mix(acSoft, vec3(0.90, 0.92, 0.96), 0.18);
        vec3 plateBot = mix(acSoft, vec3(0.12, 0.14, 0.22), 0.26);
        vec3 plateCol = mix(plateTop, plateBot, vy);

        vec3 glyphCol = mix(vec3(1.0), acSoft, mix(0.06, 0.22, vy)) * mix(0.84, 1.0, lum);
        vec3 rimCol = mix(acSoft, vec3(1.0), 0.62);

        outRgb = mix(plateCol, rimCol, rim * 0.78);
        outRgb = mix(outRgb, glyphCol, glyph);
        float plateA = mix(0.48, 0.64, clamp(a * 3.2, 0.0, 1.0)) * smoothstep(0.004, 0.032, a);
        outA = clamp(mix(plateA, clamp(a * 1.15, 0.62, 0.98), glyph), 0.0, 1.0);
    }

    outRgb = clamp(outRgb, 0.0, 1.0);
    if (pressed > 0.5)
        outRgb *= 0.70;

    fragColor = vec4(outRgb * outA, outA) * qt_Opacity;
}
