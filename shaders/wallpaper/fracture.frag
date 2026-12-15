#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float randomSeed;
    vec2 resolution;
    vec2 fromImageSize;
    vec2 toImageSize;
    vec4 matugenPrimary;
    vec4 matugenSecondary;
    vec4 matugenTertiary;
    vec4 matugenSurface;
    vec4 matugenOnSurface;
};

layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;

const float PI = 3.14159265359;

vec2 cropUv(vec2 uv, vec2 imageSize) {
    float viewportAspect = resolution.x / max(resolution.y, 1.0);
    float imageAspect = imageSize.x / max(imageSize.y, 1.0);

    if (imageAspect > viewportAspect) {
        float visibleWidth = viewportAspect / imageAspect;
        uv.x = 0.5 + (uv.x - 0.5) * visibleWidth;
    } else {
        float visibleHeight = imageAspect / viewportAspect;
        uv.y = 0.5 + (uv.y - 0.5) * visibleHeight;
    }

    return clamp(uv, vec2(0.001), vec2(0.999));
}

vec4 fromAt(vec2 uv) {
    return texture(fromSource, cropUv(uv, fromImageSize));
}

vec4 toAt(vec2 uv) {
    return texture(toSource, cropUv(uv, toImageSize));
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + vec2(45.32));
    return fract(p.x * p.y);
}

float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

// Each Voronoi shard gets its own vertex count, rotation and strongly varied
// vertex radii, rather than the nearly regular polygons used previously.
float polygonRadius(vec2 direction, vec2 cell) {
    float angle = atan(direction.y, direction.x);
    if (angle < 0.0)
        angle += 2.0 * PI;

    vec2 seedOffset = vec2(randomSeed * 73.1, randomSeed * 19.7);
    float shapeSeed = hash21(cell + seedOffset + vec2(2.1, 9.3));
    float vertexCount = 3.0 + floor(shapeSeed * 6.0);
    float rotation = hash21(cell + seedOffset + vec2(17.3, 41.7));
    float warpedAngle = angle / (2.0 * PI) + rotation
        + sin(angle * 3.0 + shapeSeed * 2.0 * PI) * 0.035;
    float position = fract(warpedAngle) * vertexCount;
    float index = floor(position);
    float blend = fract(position);

    float radiusA = mix(0.22, 0.62,
        hash21(cell + seedOffset + vec2(index, 57.1)));
    float radiusB = mix(0.22, 0.62,
        hash21(cell + seedOffset
            + vec2(mod(index + 1.0, vertexCount), 57.1)));

    return mix(radiusA, radiusB, blend);
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float rawProgress = clamp(progress, 0.0, 1.0);

    if (rawProgress <= 0.0) {
        fragColor = fromAt(uv) * qt_Opacity;
        return;
    }
    if (rawProgress >= 1.0) {
        fragColor = toAt(uv) * qt_Opacity;
        return;
    }

    // The quadratic pre-ease gives the breakup a slower, softer beginning.
    float p = smootherstep01(rawProgress * rawProgress);
    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 grid = vec2(22.0 * aspect / 1.7777778, 12.0);
    vec2 point = uv * grid;
    vec2 baseCell = floor(point);

    float nearestDistance = 1e6;
    float secondDistance = 1e6;
    vec2 nearestCell = vec2(0.0);
    vec2 nearestCenter = vec2(0.0);

    // Heavily jittered Voronoi sites produce uneven, independently shaped
    // fragments instead of a visibly regular grid.
    vec2 seedOffset = vec2(randomSeed * 57.1, randomSeed * 23.7);
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            vec2 cell = baseCell + vec2(float(x), float(y));
            vec2 randomOffset = vec2(
                hash21(cell + seedOffset + vec2(12.7, 3.1)),
                hash21(cell + seedOffset + vec2(4.2, 91.7))
            );
            vec2 center = cell + 0.5 + (randomOffset - 0.5) * 0.92;
            float distanceToCenter = length(point - center);

            if (distanceToCenter < nearestDistance) {
                secondDistance = nearestDistance;
                nearestDistance = distanceToCenter;
                nearestCell = cell;
                nearestCenter = center;
            } else if (distanceToCenter < secondDistance) {
                secondDistance = distanceToCenter;
            }
        }
    }

    float delay = 0.025
        + hash21(nearestCell + seedOffset + vec2(37.1, 81.3)) * 0.36;
    float localProgress = clamp(
        (p - delay) / max(1.0 - delay, 0.001), 0.0, 1.0
    );
    float cellProgress = smootherstep01(localProgress);

    float shapeProgress = smootherstep01(cellProgress / 0.26);
    vec2 radialOffset = (point - nearestCenter) / grid;
    vec2 destinationUv = clamp(
        uv - radialOffset * (1.0 - cellProgress) * 0.15,
        vec2(0.001), vec2(0.999)
    );

    vec4 oldColor = fromAt(uv);
    vec4 newColor = toAt(destinationUv);
    vec4 result = mix(oldColor, newColor, smootherstep01(cellProgress));

    float extent = length(point - nearestCenter);
    vec2 radialDirection = (point - nearestCenter) / max(extent, 0.0001);
    float squareRadius = 0.5 / max(
        max(abs(radialDirection.x), abs(radialDirection.y)), 0.001
    );
    float irregularRadius = polygonRadius(radialDirection, nearestCell);
    float boundary = mix(squareRadius, irregularRadius, shapeProgress);
    float edgeAA = max(fwidth(extent) * 1.25, 0.003);
    float polygonInside = 1.0 - smoothstep(
        boundary - edgeAA, boundary + edgeAA, extent
    );

    float edgeAlpha = mix(1.0, polygonInside, shapeProgress);
    float polygonEdge = 1.0 - smoothstep(
        boundary - 0.045, boundary - 0.012, extent
    );
    float edgeGlow = polygonEdge * sin(PI * cellProgress)
        * shapeProgress * 0.24;

    result.rgb *= 1.0 - polygonEdge * shapeProgress * 0.08;
    result.rgb += matugenTertiary.rgb * edgeGlow;
    result.a *= edgeAlpha;

    float borderDistance = max(0.0, 0.5 * (secondDistance - nearestDistance));
    float border = 1.0 - smoothstep(0.008, 0.060, borderDistance);
    result.rgb += matugenPrimary.rgb * border
        * sin(PI * cellProgress) * 0.10;

    fragColor = result * qt_Opacity;
}
