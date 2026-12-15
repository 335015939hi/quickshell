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

vec2 sitePosition(vec2 cell, vec2 seedOffset) {
    vec2 jitter = vec2(
        hash21(cell + seedOffset + vec2(12.7, 3.1)),
        hash21(cell + seedOffset + vec2(4.2, 91.7))
    );
    // One jittered site per grid cell creates a continuous Voronoi partition:
    // irregular convex polygons with no gaps, overlaps, or tile-shaped masks.
    return cell + 0.5 + (jitter - 0.5) * 0.84;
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

    float p = smootherstep01(rawProgress);
    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 grid = vec2(22.0 * aspect / 1.7777778, 12.0);
    vec2 point = uv * grid;
    vec2 baseCell = floor(point);
    vec2 seedOffset = vec2(randomSeed * 57.1, randomSeed * 23.7);

    float nearestDistance = 1e6;
    vec2 nearestCell = vec2(0.0);

    // Find the polygon owning this pixel. The tessellation is fixed for the
    // whole transition; only each polygon's reveal timing changes.
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            vec2 cell = baseCell + vec2(float(x), float(y));
            vec2 site = sitePosition(cell, seedOffset);
            float d = length(point - site);
            if (d < nearestDistance) {
                nearestDistance = d;
                nearestCell = cell;
            }
        }
    }

    // Independent random delays and durations make the irregular polygons
    // reveal in a shuffled order, like random-tiles, without moving their edges.
    float order = hash21(nearestCell + seedOffset + vec2(37.1, 81.3));
    float durationSeed = hash21(nearestCell + seedOffset + vec2(19.7, 43.9));
    float delay = 0.02 + order * 0.75;
    float duration = mix(0.15, 0.19, durationSeed);
    float polygonProgress = smootherstep01(
        (p - delay) / max(duration, 0.001)
    );

    vec4 oldColor = fromAt(uv);
    vec4 newColor = toAt(uv);
    fragColor = mix(oldColor, newColor, polygonProgress) * qt_Opacity;
}
