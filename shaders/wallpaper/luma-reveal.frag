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

    // Select one of four variants once per transition from the transition seed:
    // 0: new-image luminance, dark first (the original luma-reveal behavior)
    // 1: new-image luminance, bright first
    // 2: old-image luminance, bright first
    // 3: old-image luminance, dark first
    float variantNoise = hash21(vec2(
        randomSeed * 127.1,
        randomSeed * 311.7
    ));
    int variant = int(floor(variantNoise * 4.0));

    bool useOldBrightness = variant >= 2;
    bool brightFirst = variant == 1 || variant == 2;

    vec3 orderingColor = useOldBrightness ? oldColor.rgb : newColor.rgb;

    // Keep the original luma-reveal FBM field and edge softness for every mode.
    vec2 seedOffset = vec2(randomSeed * 83.1, randomSeed * 197.7);
    float grain = fbm(uv * resolution / 95.0 + seedOffset) - 0.5;
    float score = luminance(orderingColor) + grain * 0.24;

    // Invert the luminance score, rather than changing the noise or edge,
    // when the brightest regions should appear first.
    if (brightFirst)
        score = 1.0 - score;

    float threshold = mix(-0.14, 1.14, p);
    float mask = smoothstep(score - 0.13, score + 0.13, threshold);

    fragColor = mix(oldColor, newColor, clamp(mask, 0.0, 1.0)) * qt_Opacity;
}
