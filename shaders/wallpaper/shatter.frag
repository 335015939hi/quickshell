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

vec2 hash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

vec2 rotate2d(vec2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat2(c, -s, s, c) * p;
}

// Randomly positioned Voronoi sites are stored in spatial-hash buckets only
// to make them searchable. The bucket boundaries are never used as fragment
// edges: all visible shards are defined by nearest-site bisectors.
vec2 shardSite(vec2 bucket, vec2 seedOffset) {
    vec2 position = hash22(bucket + seedOffset + vec2(12.7, 3.1));
    return bucket + position;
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

    // This scale is only a spatial hash for randomly scattered sites. A
    // Voronoi search, not a rectangular tile or polygon lattice, defines
    // every visible crack and every shard.
    vec2 bucketScale = vec2(8.0 * aspect, 8.0);
    vec2 point = uv * bucketScale;
    vec2 outputBucket = floor(point);
    vec2 seedOffset = vec2(randomSeed * 43.7, randomSeed * 91.3);

    vec2 impactPoint = mix(
        vec2(0.10),
        vec2(0.90),
        vec2(
            hash21(vec2(randomSeed * 127.1, 3.7)),
            hash21(vec2(randomSeed * 311.7, 17.9))
        )
    );

    vec2 corner00 = (vec2(0.0, 0.0) - impactPoint) * vec2(aspect, 1.0);
    vec2 corner10 = (vec2(1.0, 0.0) - impactPoint) * vec2(aspect, 1.0);
    vec2 corner01 = (vec2(0.0, 1.0) - impactPoint) * vec2(aspect, 1.0);
    vec2 corner11 = (vec2(1.0, 1.0) - impactPoint) * vec2(aspect, 1.0);
    float maxRadius = max(
        max(length(corner00), length(corner10)),
        max(length(corner01), length(corner11))
    );

    // The crack front expands through the shared Voronoi boundary network.
    float waveProgress = smootherstep01(rawProgress / 0.42);
    float waveRadius = waveProgress * maxRadius;
    float waveAA = 0.018;

    float bestAlpha = 0.0;
    vec4 bestShard = vec4(0.0);

    // Shards are searched above and around the output pixel because the
    // fragments fall down as well as flying slightly outward from impact.
    for (int y = -3; y <= 1; ++y) {
        for (int x = -2; x <= 2; ++x) {
            vec2 bucket = outputBucket + vec2(float(x), float(y));
            vec2 site = shardSite(bucket, seedOffset);
            vec2 siteUv = site / bucketScale;

            vec2 radial = (siteUv - impactPoint) * vec2(aspect, 1.0);
            float distanceFromImpact = length(radial);
            float distanceOrder = clamp(
                distanceFromImpact / max(maxRadius, 0.001), 0.0, 1.0
            );

            vec2 randomValues = hash22(
                bucket + seedOffset + vec2(29.1, 73.7)
            );
            float seed = randomValues.x;
            vec2 randomVector = randomValues.yx - 0.5;

            // The impact reaches central pieces first; later pieces are
            // thrown out with a much stronger downward gravity component.
            float breakStart = 0.035 + distanceOrder * 0.31 + seed * 0.035;
            float shardProgress = smootherstep01(
                (p - breakStart) / max(0.94 - breakStart, 0.001)
            );
            float fall = shardProgress * shardProgress;

            vec2 radialDirection = normalize(radial + vec2(0.0001, 0.0));
            vec2 tangent = vec2(-radialDirection.y, radialDirection.x);
            vec2 displacementScreen =
                radialDirection * (0.055 + seed * 0.045) * fall
                + tangent * randomVector.x * 0.020 * fall
                + vec2(
                    randomVector.y * 0.010 * fall,
                    (0.30 + seed * 0.16) * fall * fall
                );
            vec2 displacement = displacementScreen
                * bucketScale / vec2(aspect, 1.0);

            float spin = (seed - 0.5) * 1.35 * fall
                + randomVector.x * 0.35 * fall;
            float scale = mix(1.0, 0.90, shardProgress);

            // Inverse-transform the output pixel into this candidate shard.
            vec2 sourcePoint = site + rotate2d(
                point - site - displacement, -spin
            ) / max(scale, 0.001);

            // Check this transformed point against nearby random sites.
            // The resulting bisectors are the same polygons shown as cracks.
            float ownDistance = length(sourcePoint - site);
            float nearestOther = 1e6;
            for (int neighborY = -1; neighborY <= 1; ++neighborY) {
                for (int neighborX = -1; neighborX <= 1; ++neighborX) {
                    if (neighborX == 0 && neighborY == 0)
                        continue;

                    vec2 neighborBucket = bucket
                        + vec2(float(neighborX), float(neighborY));
                    vec2 neighborSite = shardSite(
                        neighborBucket, seedOffset
                    );
                    nearestOther = min(
                        nearestOther,
                        length(sourcePoint - neighborSite)
                    );
                }
            }

            if (ownDistance >= nearestOther)
                continue;

            float edgeDistance = nearestOther - ownDistance;
            vec2 sourceUv = sourcePoint / bucketScale;
            float sourceImpactDistance = length(
                (sourceUv - impactPoint) * vec2(aspect, 1.0)
            );

            float crackReached = 1.0 - smoothstep(
                waveRadius - waveAA,
                waveRadius + waveAA,
                sourceImpactDistance
            );
            float crackWidth = mix(0.055, 0.090, randomVector.y + 0.5);
            float crackAA = max(fwidth(edgeDistance) * 1.5, 0.004);
            float crackEdge = 1.0 - smoothstep(
                crackWidth, crackWidth + crackAA, edgeDistance
            );
            float crack = crackEdge * crackReached;

            vec4 shard = texture(
                fromSource,
                clamp(sourceUv, vec2(0.001), vec2(0.999))
            );

            // Dark glass fissures remain attached to the moving polygon.
            shard.rgb = mix(shard.rgb, matugenSurface.rgb, crack * 0.82);
            float crackFront = exp(
                -abs(sourceImpactDistance - waveRadius) * 90.0
            ) * crackEdge * crackReached;
            shard.rgb += matugenOnSurface.rgb * crackFront * 0.16;

            float shardFade = smootherstep01(
                (shardProgress - 0.62) / 0.34
            );
            float alpha = 1.0 - shardFade;

            if (alpha > bestAlpha) {
                bestAlpha = alpha;
                bestShard = shard;
            }
        }
    }

    vec4 result = mix(newColor, bestShard, bestAlpha);
    fragColor = result * qt_Opacity;
}
