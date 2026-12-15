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

// Random sites are stored in spatial-hash buckets for efficient lookup.
// The buckets are not rendered: Voronoi bisectors define the fragment shapes.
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

    float aspect = resolution.x / max(resolution.y, 1.0);

    // A random impact point determines the direction each fragment travels.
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

    float bestAlpha = 0.0;
    vec4 bestShard = vec4(0.0);

    // Search neighboring sites because displaced fragments can move across
    // their original spatial-hash buckets.
    for (int y = -3; y <= 1; ++y) {
        for (int x = -2; x <= 2; ++x) {
            vec2 bucket = outputBucket + vec2(float(x), float(y));
            vec2 site = shardSite(bucket, seedOffset);
            vec2 siteUv = site / bucketScale;

            vec2 radial = (siteUv - impactPoint) * vec2(aspect, 1.0);
            vec2 radialDirection = normalize(radial + vec2(0.0001, 0.0));
            vec2 tangent = vec2(-radialDirection.y, radialDirection.x);

            vec2 randomValues = hash22(
                bucket + seedOffset + vec2(29.1, 73.7)
            );
            float seed = randomValues.x;
            vec2 randomVector = randomValues.yx - 0.5;

            // Every fragment starts moving as soon as the transition starts.
            // Small per-fragment speed differences keep the breakup organic.
            float shardProgress = clamp(
                rawProgress / (0.76 + seed * 0.12), 0.0, 1.0
            );
            float fall = shardProgress * shardProgress;

            vec2 displacementScreen =
                radialDirection * (0.065 + seed * 0.055) * fall
                + tangent * randomVector.x * 0.025 * fall
                + vec2(
                    randomVector.y * 0.015 * fall,
                    (0.48 + seed * 0.35) * fall
                );
            vec2 displacement = displacementScreen
                * bucketScale / vec2(aspect, 1.0);

            float spin = (seed - 0.5) * 1.55 * fall
                + randomVector.x * 0.45 * fall;
            float scale = mix(1.0, 0.88, shardProgress);

            // Inverse-transform the output pixel into this candidate fragment.
            vec2 sourcePoint = site + rotate2d(
                point - site - displacement, -spin
            ) / max(scale, 0.001);

            // Keep only pixels belonging to this fragment's Voronoi polygon.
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

            vec2 sourceUv = sourcePoint / bucketScale;
            vec4 shard = texture(
                fromSource,
                clamp(sourceUv, vec2(0.001), vec2(0.999))
            );

            // Fragments fall and fade away, exposing the incoming wallpaper.
            float shardFade = smootherstep01(
                (shardProgress - 0.60) / 0.36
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
