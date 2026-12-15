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

vec2 sitePosition(vec2 cell, vec2 grid, vec2 impactPoint, vec2 seedOffset) {
    vec2 jitter = hash22(cell + seedOffset + vec2(12.7, 3.1));
    vec2 site = cell + 0.5 + (jitter - 0.5) * 0.84;

    vec2 impactCell = floor(impactPoint * grid);
    if (all(equal(cell, impactCell)))
        site = mix(site, impactPoint * grid, 0.72);

    return site;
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
    vec2 grid = vec2(20.0 * aspect / 1.7777778, 11.0);
    vec2 point = uv * grid;
    vec2 outputCell = floor(point);
    vec2 seedOffset = vec2(randomSeed * 43.7, randomSeed * 91.3);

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

    // Precompute this pixel's local Voronoi sites once. Their shared
    // bisectors define both the visible cracks and the moving shard shapes.
    vec2 sites[9];
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            int index = (y + 1) * 3 + (x + 1);
            vec2 cell = outputCell + vec2(float(x), float(y));
            sites[index] = sitePosition(cell, grid, impactPoint, seedOffset);
        }
    }

    float waveProgress = smootherstep01(rawProgress / 0.43);
    float waveRadius = waveProgress * maxImpactRadius;
    float waveAA = 0.025;

    float bestAlpha = 0.0;
    vec4 bestShard = vec4(0.0);

    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            int siteIndex = (y + 1) * 3 + (x + 1);
            vec2 cell = outputCell + vec2(float(x), float(y));
            vec2 site = sites[siteIndex];
            vec2 siteUv = site / grid;

            vec2 radial = (siteUv - impactPoint) * vec2(aspect, 1.0);
            float distanceFromImpact = length(radial);
            float distanceOrder = clamp(
                distanceFromImpact / max(maxImpactRadius, 0.001), 0.0, 1.0
            );

            vec2 cellRandom = hash22(
                cell + seedOffset + vec2(29.1, 73.7)
            );
            float seed = cellRandom.x;
            vec2 randomVector = cellRandom.yx - 0.5;

            float breakStart = 0.08 + distanceOrder * 0.34 + seed * 0.035;
            float shardProgress = smootherstep01(
                (p - breakStart) / max(0.94 - breakStart, 0.001)
            );
            float fall = shardProgress * shardProgress;

            vec2 radialDirection = normalize(radial + vec2(0.0001, 0.0));
            vec2 tangent = vec2(-radialDirection.y, radialDirection.x);
            vec2 displacementScreen =
                radialDirection * (0.010 + seed * 0.009) * fall
                + tangent * randomVector.x * 0.004 * fall
                + vec2(
                    randomVector.y * 0.002 * fall,
                    (0.004 + seed * 0.004) * fall * fall
                );
            vec2 motion = displacementScreen * grid / vec2(aspect, 1.0);

            float spin = (seed - 0.5) * 0.32 * fall;
            float shardScale = mix(1.0, 0.96, shardProgress);
            vec2 sourcePoint = site + rotate2d(
                point - site - motion, -spin
            ) / max(shardScale, 0.001);

            float ownDistance = length(sourcePoint - site);
            float nearestOther = 1e6;
            for (int neighborY = -1; neighborY <= 1; ++neighborY) {
                for (int neighborX = -1; neighborX <= 1; ++neighborX) {
                    if (neighborX == 0 && neighborY == 0)
                        continue;

                    int nx = x + neighborX;
                    int ny = y + neighborY;
                    if (nx < -1 || nx > 1 || ny < -1 || ny > 1)
                        continue;

                    int neighborIndex = (ny + 1) * 3 + (nx + 1);
                    nearestOther = min(
                        nearestOther,
                        length(sourcePoint - sites[neighborIndex])
                    );
                }
            }

            float edgeDistance = max(nearestOther - ownDistance, 0.0);
            if (ownDistance > nearestOther)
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

            float crackWidth = mix(0.022, 0.038, randomVector.y + 0.5);
            float crackAA = max(fwidth(edgeDistance), 0.004);
            float crackEdge = 1.0 - smoothstep(
                crackWidth, crackWidth + crackAA * 2.0, edgeDistance
            );
            float crack = crackEdge * crackReached;

            vec4 shard = texture(
                fromSource,
                clamp(sourceUv, vec2(0.001), vec2(0.999))
            );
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

    vec4 result = mix(newColor, bestShard, bestAlpha);
    fragColor = result * qt_Opacity;
}
