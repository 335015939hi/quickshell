#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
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

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float rawProgress = clamp(progress, 0.0, 1.0);
    float p = smootherstep01(rawProgress);

    if (p <= 0.0) {
        fragColor = fromAt(uv) * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = toAt(uv) * qt_Opacity;
        return;
    }

    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 grid = vec2(22.0 * aspect / 1.7777778, 12.0);
    vec2 point = uv * grid;
    vec2 baseCell = floor(point);

    float nearestDistance = 1e6;
    float secondDistance = 1e6;
    vec2 nearestCell = vec2(0.0);
    vec2 nearestCenter = vec2(0.0);

    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            vec2 cell = baseCell + vec2(float(x), float(y));
            vec2 randomOffset = vec2(
                hash21(cell + vec2(12.7, 3.1)),
                hash21(cell + vec2(4.2, 91.7))
            );
            vec2 center = cell + 0.5 + (randomOffset - 0.5) * 0.66;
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

    float delay = 0.10 + hash21(nearestCell + vec2(37.1, 81.3)) * 0.54;
    float localProgress = clamp((p - delay) / max(1.0 - delay, 0.001), 0.0, 1.0);
    float cellProgress = smootherstep01(localProgress);
    float reveal = smootherstep01(cellProgress);

    vec2 radialOffset = (point - nearestCenter) / grid;
    vec2 destinationUv = clamp(
        uv - radialOffset * (1.0 - cellProgress) * 0.15,
        vec2(0.001), vec2(0.999)
    );

    vec4 oldColor = fromAt(uv);
    vec4 newColor = toAt(destinationUv);
    vec4 result = mix(oldColor, newColor, reveal);

    float borderDistance = max(0.0, 0.5 * (secondDistance - nearestDistance));
    float border = 1.0 - smoothstep(0.008, 0.060, borderDistance);
    float borderGlow = border * sin(PI * cellProgress) * 0.20;

    result.rgb *= 1.0 - border * (1.0 - cellProgress) * 0.10;
    result.rgb += matugenTertiary.rgb * borderGlow;

    fragColor = result * qt_Opacity;
}
