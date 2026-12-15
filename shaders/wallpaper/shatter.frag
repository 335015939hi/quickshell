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

float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + vec2(45.32));
    return fract(p.x * p.y);
}

vec2 rotate2d(vec2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat2(c, -s, s, c) * p;
}

vec2 sitePosition(vec2 cell, vec2 grid, vec2 impactPoint, vec2 seedOffset) {
    vec2 jitter = vec2(
        hash21(cell + seedOffset + vec2(12.7, 3.1)),
        hash21(cell + seedOffset + vec2(4.2, 91.7))
    );
    vec2 site = cell + 0.5 + (jitter - 0.5) * 0.84;

    // Pull the struck cell's site toward the impact, producing a compact
    // central fracture from which the surrounding polygon network spreads.
    vec2 impactCell = floor(impactPoint * grid);
    if (all(equal(cell, impactCell)))
        site = mix(site, impactPoint * grid, 0.72);

    return site;
}

// The exact same Voronoi boundaries define both the visible cracks and the
// polygons that later move away as glass shards.
float cellMembership(
    vec2 point,
    vec2 cell,
    vec2 grid,
    vec2 impactPoint,
    vec2 seedOffset,
    out float edgeDistance
) {
    vec2 ownSite = sitePosition(cell, grid, impactPoint, seedOffset);
    float ownDistance = length(point - ownSite);
    float nearestOther = 1e6;

    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            if (x == 0 && y == 0)
                continue;

            vec2 otherCell = cell + vec2(float(x), float(y));
            vec2 otherSite = sitePosition(
                otherCell, grid, impactPoint, seedOffset
            );
            nearestOther = min(nearestOther, length(point - otherSite));
        }
    }

    edgeDistance = max(nearestOther - ownDistance, 0.0);
    return step(ownDistance, nearestOther);
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float rawProgress = clamp(progress, 0.0, 1.0);
    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);

    if (rawProgress <= 0.0) {
        fragColor = oldColor * qt_Opacity;
        return;
    }
    if (rawProgress >= 1.0) {
        fragColor = newColor * qt_Opacity;
        return;
    }

    float p = smootherstep01(rawProgress);
    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 grid = vec2(23.0 * aspect / 1.7777778, 13.0);
    vec2 point = uv * grid;
    vec2 outputCell = floor(point);
    vec2 seedOffset = vec2(randomSeed * 43.7, randomSeed * 91.3);

    // Randomized impact location, kept fixed for the entire transition.
    vec2 impactPoint = mix(
        vec2(0.18),
        vec2(0.82),
        vec2(
            hash21(vec2(randomSeed * 127.1, 3.7)),
            hash21(vec2(randomSeed * 311.7, 17.9))
        )
    );

    vec2 corner00 = (vec2(0.0) - impactPoint) * vec2(aspect, 1.0);
    vec2 corner10 = (vec2(1.0, 0.0) - impactPoint) * vec2(aspect, 1.0);
    vec2 corner01 = (vec2(0.0, 1.0) - impactPoint) * vec2(aspect, 1.0);
    vec2 corner11 = (vec2(1.0) - impactPoint) * vec2(aspect, 1.0);
    float maxImpactRadius = max(
        max(length(corner00), length(corner10)),
        max(length(corner01), length(corner11))
    );

    // A radial wave exposes polygon boundaries outward from the impact.
    // The lines are the actual Voronoi edges, not independent radial spokes.
    float waveProgress = smootherstep01(rawProgress / 0.43);
    float waveRadius = waveProgress * maxImpactRadius;
    float waveAA = 0.025;

    float bestAlpha = 0.0;
    vec4 bestShard = vec4(0.0);

    // Each source polygon is transformed as one rigid fragment. Search the
    // neighboring source cells because a shard can move across a cell edge.
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            vec2 cell = outputCell + vec2(float(x), float(y));
            vec2 site = sitePosition(cell, grid, impactPoint, seedOffset);
            vec2 siteUv = site / grid;

            vec2 radial = (siteUv - impactPoint) * vec2(aspect, 1.0);
            float distanceFromImpact = length(radial);
            float distanceOrder = clamp(
                distanceFromImpact / max(maxImpactRadius, 0.001), 0.0, 1.0
            );

            float seed = hash21(cell + seedOffset + vec2(29.1, 73.7));
            vec2 randomVector = vec2(
                hash21(cell + seedOffset + vec2(13.7, 5.1)),
                hash21(cell + seedOffset + vec2(41.3, 17.9))
            ) - 0.5;

            // Nearby pieces break first. The outer cells follow the expanding
            // crack wave, then drift outward and downward under gravity.
            float breakStart = 0.08 + distanceOrder * 0.34 + seed * 0.035;
            float shardProgress = smootherstep01(
                (p - breakStart) / max(0.94 - breakStart, 0.001)
            );
            float fall = shardProgress * shardProgress;

            vec2 radialDirection = normalize(radial + vec2(0.0001, 0.0));
            vec2 tangent = vec2(-radialDirection.y, radialDirection.x);
            vec2 displacementScreen =
                radialDirection * (0.018 + seed * 0.028) * fall
                + tangent * randomVector.x * 0.010 * fall
                + vec2(
                    randomVector.y * 0.006 * fall,
                    (0.010 + seed * 0.020) * fall * fall
                );
            vec2 motion = displacementScreen * grid / vec2(aspect, 1.0);

            float spin = (seed - 0.5) * 0.46 * fall;
            float shardScale = mix(1.0, 0.94, shardProgress);
            vec2 sourcePoint = site + rotate2d(
                point - site - motion, -spin
            ) / max(shardScale, 0.001);

            float edgeDistance = 0.0;
            float inside = cellMembership(
                sourcePoint, cell, grid, impactPoint, seedOffset, edgeDistance
            );
            if (inside < 0.5)
                continue;

            vec2 sourceUv = sourcePoint / grid;
            float sourceImpactDistance = length(
                (sourceUv - impactPoint) * vec2(aspect, 1.0)
            );
            float crackReached = 1.0 - smoothstep(
                waveRadius - waveAA,
                waveRadius + waveAA,
                sourceImpactDistance
            );

            float crackWidth = mix(
                0.022,
                0.038,
                hash21(cell + seedOffset + vec2(53.7, 11.3))
            );
            float crackEdge = 1.0 - smoothstep(
                crackWidth, crackWidth + 0.025, edgeDistance
            );
            float crack = crackEdge * crackReached;

            vec4 shard = texture(
                fromSource,
                clamp(sourceUv, vec2(0.001), vec2(0.999))
            );
            // Fine dark edges travel with the exact polygon fragments.
            shard.rgb = mix(shard.rgb, matugenSurface.rgb, crack * 0.68);

            float crackFront = exp(
                -abs(sourceImpactDistance - waveRadius) * 85.0
            ) * crackEdge * crackReached;
            shard.rgb += matugenOnSurface.rgb * crackFront * 0.12;

            float shardFade = smootherstep01(
                (shardProgress - 0.66) / 0.34
            );
            float alpha = 1.0 - shardFade;

            if (alpha > bestAlpha) {
                bestAlpha = alpha;
                bestShard = shard;
            }
        }
    }

    // Empty spaces between falling polygons reveal the next wallpaper.
    vec4 result = mix(newColor, bestShard, bestAlpha);
    fragColor = result * qt_Opacity;
}
