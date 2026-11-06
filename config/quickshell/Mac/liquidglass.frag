#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    vec2 glassSize;
    vec2 srcSize;
    vec2 srcOffset;
    float pad;
    float radius;
    float bezel;
    float thickness;
    float dispersion;
    float blurPx;
    float tintMix;
    float saturation;
    float dark;
    float debug;
    float rim;
    float grain;
    float magnify;
    float shadowAmt;
    float rimTint;
    float ringW;
    float flatInner;
    float flatMode;
};

layout(binding = 1) uniform sampler2D src;

float roundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float smax(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (a - b) / k, 0.0, 1.0);
    return mix(b, a, h) + k * h * (1.0 - h);
}

void main() {
    vec2 px = qt_TexCoord0 * itemSize;
    vec2 center = vec2(pad) + glassSize * 0.5;
    vec2 q = px - center;
    vec2 hs = glassSize * 0.5;
    float r = min(radius, min(hs.x, hs.y));

    float sd = roundBox(q, hs, r);
    float sds = roundBox(q - vec2(0.0, 3.0), hs, r);
    float shadow = 0.30 * shadowAmt * (1.0 - smoothstep(-2.0, 9.0, sds));

    if (sd > 1.0) {
        fragColor = vec4(0.0, 0.0, 0.0, flatMode > 0.5 ? 0.0 : shadow) * qt_Opacity;
        return;
    }

    float cov = clamp(0.5 - sd, 0.0, 1.0);
    vec2 invSrc = 1.0 / max(srcSize, vec2(1.0));

    if (debug > 0.5) {
        vec2 rawUv = (px + srcOffset) * invSrc;
        vec4 s = textureLod(src, clamp(rawUv, 0.001, 0.999), 0.0);
        vec3 dbg = s.a < 0.01 ? vec3(1.0, 0.0, 1.0) : s.rgb / s.a;
        fragColor = vec4(dbg * cov, cov) * qt_Opacity;
        return;
    }

    // Smooth-max interior blending prevents a hard miter crease along straight-edge diagonals.
    vec2 sgn = vec2(q.x >= 0.0 ? 1.0 : -1.0, q.y >= 0.0 ? 1.0 : -1.0);
    vec2 d = abs(q) - hs + vec2(r);
    float k = max(bezel * 0.6, 6.0);
    float sdSmooth = length(max(d, 0.0)) + min(smax(d.x, d.y, k), 0.0) - r;

    vec2 g;
    if (d.x > 0.0 && d.y > 0.0) {
        g = normalize(d) * sgn;
    } else {
        float h = clamp(0.5 + 0.5 * (d.x - d.y) / k, 0.0, 1.0);
        g = normalize(vec2(h, 1.0 - h)) * sgn;
    }

    float dist = max(-sdSmooth, 0.0);
    float bw = max(bezel, 1.0);
    float u = clamp(dist / bw, 0.0, 1.0);

    float t = 1.0 - u;
    float t4 = t * t * t * t;
    float slope = clamp((t * t * t) / pow(max(1.0 - t4, 1e-4), 0.75), 0.0, 3.0);
    vec3 n = normalize(vec3(g * slope, 1.0));

    vec3 refr = refract(vec3(0.0, 0.0, -1.0), n, 1.0 / 1.5);
    vec2 refrOff = refr.xy * thickness / max(-refr.z, 0.25);
    vec2 magOff = vec2(0.0, -q.y * clamp(magnify * 1.5, -0.5, 0.5));
    vec2 samplePx = px + refrOff + magOff;

    float lod = clamp(log2(max(blurPx, 1.0)), 0.0, 6.0);
    vec3 col;
    float aBase;
    if (u < 1.0 && dispersion > 0.001) {
        float disp = dispersion * 0.6 * (1.0 - u);
        vec4 sr = textureLod(src, clamp((px + refrOff * (1.0 - disp) + magOff + srcOffset) * invSrc, 0.001, 0.999), lod);
        vec4 sg = textureLod(src, clamp((samplePx + srcOffset) * invSrc, 0.001, 0.999), lod);
        vec4 sb = textureLod(src, clamp((px + refrOff * (1.0 + disp) + magOff + srcOffset) * invSrc, 0.001, 0.999), lod);
        aBase = sg.a;
        col = vec3(
            sr.a > 0.001 ? sr.r / sr.a : 0.0,
            sg.a > 0.001 ? sg.g / sg.a : 0.0,
            sb.a > 0.001 ? sb.b / sb.a : 0.0
        );
    } else {
        vec4 s = textureLod(src, clamp((samplePx + srcOffset) * invSrc, 0.001, 0.999), lod);
        aBase = s.a;
        col = aBase > 0.001 ? s.rgb / aBase : vec3(0.0);
    }

    if (aBase < 0.01) {
        aBase = 0.90;
        col = dark > 0.5 ? vec3(0.090, 0.090, 0.102) : vec3(0.969, 0.969, 0.980);
    }

    if (flatMode > 0.5) {
        aBase = 1.0;
    }

    float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = mix(vec3(luma), col, saturation);

    vec3 tintCol = dark > 0.5 ? vec3(0.08, 0.085, 0.10) : vec3(0.96, 0.97, 0.99);
    float adaptTint = clamp(tintMix * (dark > 0.5 ? mix(0.85, 1.25, luma) : mix(1.15, 0.80, luma)), 0.0, 0.95);
    col = mix(col, tintCol, adaptTint);

    if (flatMode <= 0.5) {
        float vNorm = clamp((px.y - pad) / max(glassSize.y, 1.0), 0.0, 1.0);
        col += (dark > 0.5 ? 0.035 : 0.06) * (1.0 - vNorm);
        float innerDepth = (1.0 - u) * (1.0 - clamp(flatInner, 0.0, 1.0));
        col *= 1.0 - innerDepth * (dark > 0.5 ? 0.08 : 0.04);
    }

    float ny = abs(g.y);
    float spec = ny * ny * ny;
    float topBias = mix(0.94, 1.0, step(g.y, 0.0));
    float outerEdge = 1.0 - smoothstep(0.0, 1.15, dist);
    col *= 1.0 - outerEdge * (1.0 - spec * 0.72) * mix(0.28, 0.52, dark);
    float edgeLine = smoothstep(0.0, 0.55, dist) * (1.0 - smoothstep(0.95, 2.25, dist));
    float bevelGlow = exp(-max(dist - 0.55, 0.0) / 3.4);
    float sideHint = 0.08 * smoothstep(0.15, 0.75, luma);
    vec3 rimCol = mix(vec3(1.0), mix(vec3(0.84, 0.91, 1.0), col * 1.35 + 0.16, 0.5), clamp(rimTint, 0.0, 1.0));
    col += rimCol * (edgeLine * (sideHint + spec * topBias * 0.48) + spec * topBias * bevelGlow * 0.14) * rim;

    float rw = abs(ringW);
    if (rw > 0.001) {
        float ringMask = 1.0 - smoothstep(max(rw - 0.8, 0.0), rw + 0.5, dist);
        float dirFade = ringW < 0.0 ? (1.0 - smoothstep(0.25, 0.95, abs(g.x - g.y) * 0.7071)) : 1.0;
        vec3 ringCol = dark > 0.5 ? vec3(1.0) : vec3(0.95);
        col += ringCol * ringMask * dirFade * 0.22;
    }

    float n1 = fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5453);
    float n2 = fract(sin(dot(px + vec2(17.0, 31.0), vec2(39.346, 11.135))) * 24634.6345);
    col += (n1 + n2 - 1.0) * grain;

    col = clamp(col, 0.0, 1.0);
    float aGlass = cov * aBase;
    float a = flatMode > 0.5 ? cov : aGlass + shadow * (1.0 - aGlass);
    fragColor = vec4(col * aGlass, a) * qt_Opacity;
}
