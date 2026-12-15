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
const float SQRT3 = 1.73205080757;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + vec2(45.32));
    return fract(p.x * p.y);
}

float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);

    if (p <= 0.0) {
        fragColor = texture(fromSource, uv) * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = texture(toSource, uv) * qt_Opacity;
        return;
    }

    // Construct a staggered pointy-top hexagonal lattice in pixel space.
    float radius = min(resolution.x / 28.0, resolution.y / 17.0);
    radius = max(radius, 1.0);
    float columnStep = SQRT3 * radius;
    float rowStep = 1.5 * radius;
    vec2 pixel = uv * resolution;

    float baseRow = floor((pixel.y - 0.5 * radius) / rowStep);
    float nearestDistance = 1e20;
    vec2 nearestCell = vec2(0.0);
    vec2 nearestCenter = vec2(0.0);

    for (int rowOffset = -1; rowOffset <= 1; ++rowOffset) {
        float row = baseRow + float(rowOffset);
        float rowShift = mod(row, 2.0) * 0.5;
        float baseColumn = floor(pixel.x / columnStep - rowShift);

        for (int columnOffset = -1; columnOffset <= 1; ++columnOffset) {
            float column = baseColumn + float(columnOffset);
            vec2 center = vec2(
                (column + rowShift) * columnStep,
                row * rowStep + 0.5 * radius
            );
            float distanceToCenter = length(pixel - center);
            if (distanceToCenter < nearestDistance) {
                nearestDistance = distanceToCenter;
                nearestCell = vec2(column, row);
                nearestCenter = center;
            }
        }
    }

    vec2 local = pixel - nearestCenter;
    float hexDistance = max(
        abs(local.x) * 0.8660254 + abs(local.y) * 0.5,
        abs(local.y)
    ) / (0.8660254 * radius);

    vec2 seedOffset = vec2(randomSeed * 61.7, randomSeed * 29.3);
    float delay = 0.04 + hash21(nearestCell + vec2(37.1, 81.3) + seedOffset) * 0.82;
    float localProgress = clamp(
        (p - delay) / max(1.0 - delay, 0.001),
        0.0, 1.0
    );
    float reveal = smootherstep01(localProgress);

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);
    vec4 result = mix(oldColor, newColor, reveal);

    float edge = exp(-abs(hexDistance - 1.0) * 28.0) * sin(PI * p);
    result.rgb = mix(result.rgb, matugenTertiary.rgb, edge * 0.22);
    result.rgb += matugenOnSurface.rgb * edge * 0.035;

    fragColor = result * qt_Opacity;
}
