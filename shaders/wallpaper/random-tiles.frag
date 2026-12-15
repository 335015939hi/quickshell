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

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);
    vec2 cell = floor(uv * vec2(24.0, 14.0));

    // Seed each transition so every tile gets a new reveal order, while
    // keeping the order fixed for the entire animation.
    vec2 seedOffset = vec2(randomSeed * 127.1, randomSeed * 311.7);
    float order = hash21(cell + seedOffset);
    float duration = mix(
        0.075,
        0.19,
        hash21(cell + seedOffset + vec2(7.1, 31.9))
    );
    float delay = 0.025 + order * 0.88;
    float tileProgress = smoothstep(delay, delay + duration, p);
    if (p <= 0.0)
        tileProgress = 0.0;
    else if (p >= 1.0)
        tileProgress = 1.0;

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);
    fragColor = mix(oldColor, newColor, tileProgress) * qt_Opacity;
}
