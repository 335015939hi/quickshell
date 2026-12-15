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

const float PI = 3.14159265359;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + vec2(45.32));
    return fract(p.x * p.y);
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);
    float aspect = resolution.x / max(resolution.y, 1.0);

    vec2 seedOffset = vec2(randomSeed * 127.1, randomSeed * 311.7);
    vec2 center = mix(
        vec2(0.08),
        vec2(0.92),
        vec2(
            hash21(seedOffset + vec2(11.7, 3.1)),
            hash21(seedOffset + vec2(41.3, 17.9))
        )
    );

    vec2 centered = (uv - center) * vec2(aspect, 1.0);
    float angle = atan(centered.y, centered.x);
    float distanceFromCenter = length(centered);
    float spikes = 0.11 * (0.5 + 0.5 * cos(angle * 14.0));
    float shapedDistance = distanceFromCenter - spikes;

    vec2 corner00 = (vec2(0.0, 0.0) - center) * vec2(aspect, 1.0);
    vec2 corner10 = (vec2(1.0, 0.0) - center) * vec2(aspect, 1.0);
    vec2 corner01 = (vec2(0.0, 1.0) - center) * vec2(aspect, 1.0);
    vec2 corner11 = (vec2(1.0, 1.0) - center) * vec2(aspect, 1.0);
    float farthestCorner = max(
        max(length(corner00), length(corner10)),
        max(length(corner01), length(corner11))
    );

    float radius = mix(-0.16, farthestCorner + 0.16, p);
    float mask = 1.0 - smoothstep(
        radius - 0.025, radius + 0.025, shapedDistance
    );

    if (p <= 0.0)
        mask = 0.0;
    else if (p >= 1.0)
        mask = 1.0;

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);
    fragColor = mix(oldColor, newColor, mask) * qt_Opacity;
}
