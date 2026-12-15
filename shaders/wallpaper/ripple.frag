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
    float aspect = resolution.x / max(resolution.y, 1.0);
    float p = clamp(progress, 0.0, 1.0);

    vec2 seedOffset = vec2(randomSeed * 127.1, randomSeed * 311.7);
    vec2 center = mix(
        vec2(0.10),
        vec2(0.90),
        vec2(
            hash21(seedOffset + vec2(19.7, 5.3)),
            hash21(seedOffset + vec2(53.1, 29.7))
        )
    );

    vec2 centered = (uv - center) * vec2(aspect, 1.0);
    float distanceFromCenter = length(centered);
    float envelope = sin(PI * p);
    float wave = sin(distanceFromCenter * 70.0 - p * 82.0)
        * 0.014 * envelope;
    vec2 direction = centered / max(distanceFromCenter, 0.0001);
    vec2 warpedUv = uv + direction * wave / vec2(aspect, 1.0);

    vec2 c00 = (vec2(0.0, 0.0) - center) * vec2(aspect, 1.0);
    vec2 c10 = (vec2(1.0, 0.0) - center) * vec2(aspect, 1.0);
    vec2 c01 = (vec2(0.0, 1.0) - center) * vec2(aspect, 1.0);
    vec2 c11 = (vec2(1.0, 1.0) - center) * vec2(aspect, 1.0);
    float farthestCorner = max(
        max(length(c00), length(c10)),
        max(length(c01), length(c11))
    );

    float radius = mix(-0.06, farthestCorner + 0.06, p);
    float mask = 1.0 - smoothstep(
        radius - 0.035, radius + 0.035, distanceFromCenter
    );

    if (p <= 0.0)
        mask = 0.0;
    else if (p >= 1.0)
        mask = 1.0;

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, clamp(warpedUv, vec2(0.0), vec2(1.0)));
    fragColor = mix(oldColor, newColor, clamp(mask, 0.0, 1.0)) * qt_Opacity;
}
