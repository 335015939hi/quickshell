#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float randomSeed;
    vec2 resolution;
    vec4 matugenPrimary;
    vec4 matugenSecondary;
    vec4 matugenTertiary;
    vec4 matugenSurface;
    vec4 matugenOnSurface;
};

layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;

// Fixed per-transition variant: luma-reveal-next-bright
const bool USE_OLD_IMAGE = false;
// 0 = bright first, 1 = dark first, 2 = red first, 3 = green first, 4 = blue first.
const int ORDER_MODE = 0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + vec2(45.32));
    return fract(p.x * p.y);
}

float noise21(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;

    for (int i = 0; i < 4; ++i) {
        value += noise21(p) * amplitude;
        p = p * 2.03 + 17.1;
        amplitude *= 0.5;
    }

    return value;
}

float luminance(vec3 color) {
    return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);

    if (p <= 0.0) {
        fragColor = oldColor * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = newColor * qt_Opacity;
        return;
    }

    // The selected source controls the ordering field, not the image being
    // composited: every variant still reveals the new wallpaper over the old.
    vec3 orderingColor = USE_OLD_IMAGE ? oldColor.rgb : newColor.rgb;

    // Keep the original luma-reveal FBM field and edge softness unchanged.
    vec2 seedOffset = vec2(randomSeed * 83.1, randomSeed * 197.7);
    float grain = fbm(uv * resolution / 95.0 + seedOffset) - 0.5;

    float score;
    if (ORDER_MODE <= 1) {
        score = luminance(orderingColor);
    } else if (ORDER_MODE == 2) {
        score = orderingColor.r;
    } else if (ORDER_MODE == 3) {
        score = orderingColor.g;
    } else {
        score = orderingColor.b;
    }

    score += grain * 0.24;

    // Dark-first uses low values first. Bright and color-channel modes use
    // high values first, so the strongest selected component appears earliest.
    if (ORDER_MODE != 1)
        score = 1.0 - score;

    float threshold = mix(-0.14, 1.14, p);
    float mask = smoothstep(score - 0.13, score + 0.13, threshold);

    fragColor = mix(oldColor, newColor, clamp(mask, 0.0, 1.0)) * qt_Opacity;
}
