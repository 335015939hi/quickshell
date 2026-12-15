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

// A different irregular convex outline is generated for every shard.
float polygonRadius(vec2 direction, vec2 cell) {
    float angle = atan(direction.y, direction.x);
    if (angle < 0.0)
        angle += 2.0 * PI;

    vec2 seedOffset = vec2(randomSeed * 43.7, randomSeed * 91.3);
    float shapeSeed = hash21(cell + seedOffset + vec2(2.1, 9.3));
    float vertexCount = 4.0 + floor(shapeSeed * 5.0);
    float rotation = hash21(cell + seedOffset + vec2(17.3, 41.7));
    float warpedAngle = angle / (2.0 * PI) + rotation
        + sin(angle * 3.0 + shapeSeed * 2.0 * PI) * 0.035;
    float position = fract(warpedAngle) * vertexCount;
    float index = floor(position);
    float blend = fract(position);

    float radiusA = mix(0.24, 0.60,
        hash21(cell + seedOffset + vec2(index, 57.1)));
    float radiusB = mix(0.24, 0.60,
        hash21(cell + seedOffset
            + vec2(mod(index + 1.0, vertexCount), 57.1)));

    return mix(radiusA, radiusB, blend);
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
    vec2 grid = max(floor(resolution / 72.0), vec2(8.0));

    // The impact point is randomized once per transition, not per frame.
    vec2 impactPoint = mix(
        vec2(0.22),
        vec2(0.78),
        vec2(
            hash21(vec2(randomSeed * 127.1, 3.7)),
            hash21(vec2(randomSeed * 311.7, 17.9))
        )
    );
    vec2 impactVector = (uv - impactPoint) * vec2(aspect, 1.0);
    float impactDistance = length(impactVector);
    float impactAngle = atan(impactVector.y, impactVector.x);
    float maxImpactRadius = length(vec2(aspect, 1.0)) * 0.70;

    // A crack front spreads from the impact before the pieces start to fall.
    float spokeCount = 18.0
        + floor(hash21(vec2(randomSeed * 53.1, 12.4)) * 11.0);
    float angleWarp = sin(impactAngle * 5.0 + randomSeed * 5.2) * 0.16
        + sin(impactAngle * 11.0 + randomSeed * 9.1) * 0.06;
    float radialCrack = abs(sin(impactAngle * spokeCount * 0.5 + angleWarp));
    float crackLine = 1.0 - smoothstep(
        0.0015, 0.006, radialCrack * max(impactDistance, 0.04)
    );
    float crackWave = smootherstep01(rawProgress / 0.28);
    float waveRadius = crackWave * maxImpactRadius;
    float reachedByCracks = 1.0 - smoothstep(
        waveRadius - 0.012, waveRadius + 0.012, impactDistance
    );
    float crackEnvelope = (1.0 - smootherstep01(
        clamp((p - 0.12) / 0.34, 0.0, 1.0)
    )) * smoothstep(0.0, 0.04, rawProgress);
    float crackMask = crackLine * reachedByCracks * crackEnvelope;

    vec2 outputCell = floor(uv * grid);
    float bestAlpha = 0.0;
    vec3 bestShard = vec3(0.0);

    // Search adjacent source cells because fragments move away from the hit.
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            vec2 cell = outputCell + vec2(float(x), float(y));
            if (cell.x < 0.0 || cell.y < 0.0
                || cell.x >= grid.x || cell.y >= grid.y)
                continue;

            vec2 seedOffset = vec2(randomSeed * 43.7, randomSeed * 91.3);
            float seed = hash21(cell + seedOffset);
            vec2 randomVector = vec2(
                hash21(cell + seedOffset + vec2(13.7, 3.1)),
                hash21(cell + seedOffset + vec2(41.3, 7.9))
            ) - 0.5;

            vec2 sourceCenter = (cell + vec2(0.5)) / grid;
            vec2 radial = (sourceCenter - impactPoint) * vec2(aspect, 1.0);
            float distanceFromImpact = length(radial);
            float distanceOrder = clamp(
                distanceFromImpact / max(maxImpactRadius, 0.001), 0.0, 1.0
            );
            vec2 direction = normalize(radial + randomVector * 0.10
                + vec2(0.0001, 0.0));

            // Near shards break first; distant shards follow the expanding hit.
            float breakStart = 0.035 + distanceOrder * 0.38 + seed * 0.05;
            float t = smootherstep01(
                (p - breakStart) / max(1.0 - breakStart, 0.001)
            );
            float fall = t * t;

            // Radial impact impulse, then gravity and a little lateral drift.
            vec2 motion = direction * (0.20 + seed * 0.50) * fall;
            motion += vec2(
                randomVector.x * 0.15 * fall,
                (0.10 + seed * 0.34) * fall * fall
            );
            vec2 destinationCenter = sourceCenter + motion / grid;

            vec2 local = (uv - destinationCenter) * grid;
            float spin = (seed - 0.5) * 3.8 * fall
                + randomVector.x * 0.35 * fall;
            float scale = mix(1.0, 0.78, smootherstep01(t));
            vec2 sourceLocal = rotate2d(local, -spin) / max(scale, 0.001);

            float extent = length(sourceLocal);
            vec2 radialDirection = sourceLocal / max(extent, 0.0001);
            float squareRadius = 0.5 / max(
                max(abs(radialDirection.x), abs(radialDirection.y)), 0.001
            );
            float irregularRadius = polygonRadius(radialDirection, cell);
            float shapeProgress = smootherstep01(t / 0.36);
            float boundary = mix(squareRadius, irregularRadius, shapeProgress);
            float edgeAA = max(fwidth(extent) * 1.25, 0.003);
            float polygonInside = 1.0 - smoothstep(
                boundary - edgeAA, boundary + edgeAA, extent
            );

            // Keep the frame intact at first, then expose gaps between shards.
            float edgeAlpha = mix(1.0, polygonInside, shapeProgress);
            float shardFade = smootherstep01((t - 0.74) / 0.26);
            float alpha = edgeAlpha * (1.0 - shardFade);

            if (alpha > bestAlpha) {
                vec2 sourceUv = sourceCenter + sourceLocal / grid;
                vec3 shard = texture(fromSource,
                    clamp(sourceUv, vec2(0.001), vec2(0.999))).rgb;
                float edge = 1.0 - smoothstep(
                    boundary - 0.050, boundary - 0.014, extent
                );
                float edgeLight = edge * shapeProgress * (1.0 - t);
                shard = mix(shard, matugenTertiary.rgb, edgeLight * 0.42);
                bestAlpha = alpha;
                bestShard = shard;
            }
        }
    }

    vec3 color = mix(newColor.rgb, bestShard, bestAlpha);

    // Dark branching cracks race ahead of the shards, like a struck pane.
    color = mix(color, matugenSurface.rgb, crackMask * 0.76);
    float crackFront = exp(-abs(impactDistance - waveRadius) * 140.0)
        * crackLine * crackEnvelope;
    color += matugenOnSurface.rgb * crackFront * 0.24;
    float impactFlash = exp(-impactDistance * 70.0)
        * (1.0 - smootherstep01(rawProgress / 0.16));
    color += matugenTertiary.rgb * impactFlash * 0.16;

    fragColor = vec4(color, newColor.a) * qt_Opacity;
}
