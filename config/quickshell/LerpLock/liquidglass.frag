#version 440
#extension GL_GOOGLE_include_directive : require
#include "_sdf.glsl"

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
    float rim;
    float grain;
    float magnify;
    float shadowAmt;
};

layout(binding = 1) uniform sampler2D src;

const float PI = 3.14159265359;
const float GOLDEN_ANGLE = 2.39996322973;

vec4 sampleBackdrop(vec2 uv, float lod) {
    vec2 invSrc = 0.5 / max(srcSize, vec2(1.0));
    return textureLod(src, clamp(uv, invSrc, vec2(1.0) - invSrc), lod);
}

void main() {
    vec2 safeItem = max(itemSize, vec2(1.0));
    vec2 safeGlass = max(glassSize, vec2(1.0));
    vec2 safeSrc = max(srcSize, vec2(1.0));

    vec2 itemPx = qt_TexCoord0 * safeItem;
    vec2 slabPx = itemPx - vec2(pad);
    vec2 halfExtents = 0.5 * safeGlass;
    vec2 p = slabPx - halfExtents;

    float r = clamp(radius, 0.0, min(halfExtents.x, halfExtents.y));
    float d = sdRoundedBox(p, halfExtents, r);
    float cov = 1.0 - smoothstep(-0.5, 0.5, d);

    float shAlpha = 0.0;
    if (shadowAmt > 0.001) {
        float shOffY = clamp(pad * 0.25, 2.0, 10.0);
        float shSigma = max(4.0, pad * 0.45);
        float sdSh = sdRoundedBox(p - vec2(0.0, shOffY), halfExtents, r);
        float falloff = exp(-0.5 * pow(max(sdSh, 0.0) / shSigma, 2.0));
        vec2 quadEdge = min(itemPx, safeItem - itemPx);
        float edgeFade = smoothstep(0.0, max(2.0, pad * 0.25), min(quadEdge.x, quadEdge.y));
        shAlpha = clamp(falloff * edgeFade * shadowAmt * 0.45, 0.0, 0.85);
    }

    if (cov <= 0.0005) {
        fragColor = vec4(0.0, 0.0, 0.0, shAlpha) * qt_Opacity;
        return;
    }

    float edgeDist = max(-d, 0.0);
    float bw = max(bezel, 1.0);
    float u = clamp(edgeDist / bw, 0.0, 1.0);

    float eps = 0.75;
    vec2 grad = vec2(
        sdRoundedBox(p + vec2(eps, 0.0), halfExtents, r) - sdRoundedBox(p - vec2(eps, 0.0), halfExtents, r),
        sdRoundedBox(p + vec2(0.0, eps), halfExtents, r) - sdRoundedBox(p - vec2(0.0, eps), halfExtents, r)
    );
    float gradLen = length(grad);
    vec2 outDir = (gradLen > 1e-5) ? (grad / gradLen) : vec2(0.0, -1.0);

    float s = 1.0 - u;
    float bevelSlope = pow(s, 1.65) * 1.45;
    vec3 N = normalize(vec3(outDir * bevelSlope, 1.0));
    vec3 R = refract(vec3(0.0, 0.0, -1.0), N, 1.0 / 1.5);
    vec2 refractPx = (R.xy / max(-R.z, 0.25)) * thickness;

    float magFactor = 1.0 + max(magnify, 0.0);
    vec2 magShift = vec2(0.0, p.y * (1.0 / magFactor - 1.0));

    vec2 centerUv = (srcOffset + slabPx + refractPx + magShift) / safeSrc;
    vec2 dispUv = (refractPx * clamp(dispersion, 0.0, 2.5) * 0.12) / safeSrc;
    bool splitChroma = dot(dispUv * safeSrc, dispUv * safeSrc) > 0.02;

    float rimTighten = mix(0.28, 1.0, smoothstep(0.0, 0.85, u));
    float effBlur = max(blurPx * rimTighten, 0.0);

    float ign = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    float baseAngle = ign * 2.0 * PI;
    float lod = clamp(log2(max(effBlur * 0.48, 1.0)), 0.0, 6.0);
    vec2 invSrc = 1.0 / safeSrc;

    vec3 acc = vec3(0.0);
    const int TAPS = 16;
    for (int i = 0; i < TAPS; ++i) {
        float rad = sqrt((float(i) + 0.5) / float(TAPS)) * effBlur;
        float ang = float(i) * GOLDEN_ANGLE + baseAngle;
        vec2 tapUv = centerUv + vec2(cos(ang), sin(ang)) * rad * invSrc;
        if (splitChroma) {
            acc.r += sampleBackdrop(tapUv - dispUv, lod).r;
            acc.g += sampleBackdrop(tapUv, lod).g;
            acc.b += sampleBackdrop(tapUv + dispUv, lod).b;
        } else {
            acc += sampleBackdrop(tapUv, lod).rgb;
        }
    }
    vec3 col = acc / float(TAPS);

    float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = max(mix(vec3(luma), col, saturation), vec3(0.0));

    float darkAmt = clamp(dark, 0.0, 1.0);
    vec3 tintColor = mix(vec3(0.96, 0.97, 1.0), vec3(0.08, 0.09, 0.12), darkAmt);
    col = mix(col, tintColor, clamp(tintMix, 0.0, 1.0));

    float vGrad = clamp(slabPx.y / safeGlass.y, 0.0, 1.0);
    col += vec3(mix(0.045, -0.045, vGrad) * mix(1.0, 0.65, darkAmt));

    vec2 lightDir = normalize(vec2(-0.62, -0.78));
    float outerRim = exp(-edgeDist * 0.72);
    float topLeftSpec = pow(max(dot(outDir, lightDir), 0.0), 1.8);
    float oppositeBounce = pow(max(dot(outDir, -lightDir), 0.0), 2.5) * 0.35;
    float rimHighlight = outerRim * (0.18 + 0.82 * topLeftSpec + oppositeBounce);

    float meniscusBand = smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.22, 0.78, u));
    float meniscus = meniscusBand * (0.25 + 0.75 * max(dot(outDir, lightDir), 0.0)) * 0.16;

    col += vec3(0.95, 0.97, 1.0) * (rimHighlight + meniscus) * rim * mix(0.65, 0.48, darkAmt);

    float fineGrain = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    col += vec3(fineGrain * grain);

    col = clamp(col, vec3(0.0), vec3(1.0));
    float alpha = cov + shAlpha * (1.0 - cov);
    fragColor = vec4(col * cov, alpha) * qt_Opacity;
}
