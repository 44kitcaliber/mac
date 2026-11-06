#version 440
// Metaball silhouette for the open-split bar (shrinking search pill + four round nav buttons).
// Build: qsb --qt6 -o spotlightmeta.frag.qsb spotlightmeta.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;      // rowSize + 2 * pad (px)
    vec2 rowSize;       // bar row (px)
    float pad;          // AA / border margin (px)
    float pillW;
    float cornerR;
    float kPill;        // pill-to-cluster smooth-union radius
    float kBtn;         // button-to-button smooth-union radius
    vec2 btn0;          // (cx, radius) along row centreline
    vec2 btn1;
    vec2 btn2;
    vec2 btn3;
    vec4 fillRgba;      // unpremultiplied
    vec4 borderRgba;    // unpremultiplied; a == 0 disables
};

float smin(float a, float b, float k)
{
    if (k <= 1e-4)
        return min(a, b);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

float sdPill(vec2 p, float pw, float h, float r)
{
    vec2 hs = vec2(max(pw, 1.0) * 0.5, h * 0.5);
    float cr = min(r, min(hs.x, hs.y));
    vec2 q = abs(p - hs) - (hs - cr);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - cr;
}

float sdBtn(vec2 p, vec2 b, float cy)
{
    return length(p - vec2(b.x, cy)) - b.y;
}

void main()
{
    vec2 p = qt_TexCoord0 * itemSize - vec2(pad);
    float halfH = rowSize.y * 0.5;

    float dp = sdPill(p, pillW, rowSize.y, cornerR);
    float db = sdBtn(p, btn0, halfH);
    db = smin(db, sdBtn(p, btn1, halfH), kBtn);
    db = smin(db, sdBtn(p, btn2, halfH), kBtn);
    db = smin(db, sdBtn(p, btn3, halfH), kBtn);
    float d = smin(dp, db, kPill);

    // Clamp vertically to bar height so overlapping circles do not bulge past the row.
    d = max(d, abs(p.y - halfH) - halfH);

    float cov = clamp(0.5 - d, 0.0, 1.0);
    if (cov <= 0.0005) {
        fragColor = vec4(0.0);
        return;
    }

    vec4 fill = vec4(fillRgba.rgb * fillRgba.a, fillRgba.a) * cov;
    if (borderRgba.a > 0.001) {
        float stroke = max(cov - clamp(0.5 - (d + 1.0), 0.0, 1.0), 0.0);
        vec4 edge = vec4(borderRgba.rgb * borderRgba.a, borderRgba.a) * stroke;
        fragColor = (edge + fill * (1.0 - edge.a)) * qt_Opacity;
    } else {
        fragColor = fill * qt_Opacity;
    }
}
