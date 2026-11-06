#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    vec2 itemSize;
    vec2 cardSize;
    float pad;
    float seed;
};

layout(binding = 1) uniform sampler2D source;

float cellHash(vec2 cell, float s) {
    return fract(sin(dot(cell, vec2(127.1, 311.7)) + s * 19.19) * 43758.5453123);
}

float speckTime(float x, float h, float prog) {
    if (prog <= 0.0) {
        return 0.0;
    }
    float nx = clamp(x / max(cardSize.x, 1.0), 0.0, 1.0);
    float delay = nx * 0.45 + h * 0.12;
    return clamp((prog - delay) / 0.43, 0.0, 1.0);
}

void main() {
    vec2 px = qt_TexCoord0 * itemSize;
    vec2 p = px - vec2(0.0, pad);
    vec2 src = p;

    // 3-step inverse-advection fixed-point solve from destination pixel back to card origin.
    for (int i = 0; i < 3; i++) {
        vec2 cell = floor(src / 2.5);
        float h = cellHash(cell, seed);
        float t = speckTime(src.x, h, progress);
        vec2 dir = normalize(vec2(1.0, -0.35 - h * 0.9));
        vec2 disp = dir * (t * t * max(pad, 1.0) * (0.85 + 0.65 * h));
        src = p - disp;
    }

    if (src.x < 0.0 || src.y < 0.0 || src.x > cardSize.x || src.y > cardSize.y) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 cell = floor(src / 2.5);
    float h = cellHash(cell, seed);
    float t = speckTime(src.x, h, progress);
    float keep = t <= 0.0 ? 1.0 : step(h * 0.85, 1.0 - t) * (1.0 - t);

    if (keep <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    vec2 uv = src / max(cardSize, vec2(1.0));
    vec4 tex = texture(source, uv);
    fragColor = tex * keep * qt_Opacity;
}
