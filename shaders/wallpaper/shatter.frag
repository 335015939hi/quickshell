#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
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
float noise21(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}
float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 4; ++i) {
        value += noise21(p) * amplitude;
        p = p * 2.03 + vec2(17.1);
        amplitude *= 0.5;
    }
    return value;
}

vec2 rotate2d(vec2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat2(c, -s, s, c) * p;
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
    vec2 outputCell = floor(uv * grid);

    float bestAlpha = 0.0;
    vec3 bestShard = vec3(0.0);

    // Search neighbouring source cells because shards physically move across
    // their original cell boundaries. The small bounded search stays cheap.
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            vec2 cell = outputCell + vec2(float(x), float(y));
            if (cell.x < 0.0 || cell.y < 0.0
                || cell.x >= grid.x || cell.y >= grid.y)
                continue;

            float seed = hash21(cell);
            vec2 sourceCenter = (cell + vec2(0.5)) / grid;
            vec2 randomVector = vec2(
                hash21(cell + vec2(13.7)),
                hash21(cell + vec2(41.3))
            ) - 0.5;

            float delay = seed * 0.12;
            float t = smootherstep01((p - delay) / max(1.0 - delay, 0.001));
            float activation = smootherstep01(t / 0.28);
            float shardFade = smootherstep01((t - 0.66) / 0.34);

            vec2 radial = (sourceCenter - vec2(0.5)) * vec2(aspect, 1.0);
            vec2 direction = normalize(radial + randomVector * 0.65
                + vec2(0.0001, 0.0));
            vec2 displacement = direction * (0.38 + seed * 0.28) * t * t;
            vec2 destinationCenter = sourceCenter + displacement / grid;

            vec2 local = (uv - destinationCenter) * grid;
            float spin = (hash21(cell + vec2(29.1)) - 0.5) * 3.4 * t;
            float scale = mix(1.0, 0.10, smootherstep01(t));
            vec2 sourceLocal = rotate2d(local, -spin) / max(scale, 0.001);
            float extent = max(abs(sourceLocal.x), abs(sourceLocal.y));

            float inside = 1.0 - smoothstep(0.47, 0.52, extent);
            // Keep the tiles fully joined at the beginning; feather their
            // boundaries only after they have started separating.
            float edgeAlpha = mix(1.0, inside, activation);
            float alpha = edgeAlpha * (1.0 - shardFade);

            if (alpha > bestAlpha) {
                vec2 sourceUv = sourceCenter + sourceLocal / grid;
                vec3 shard = texture(fromSource,
                    clamp(sourceUv, vec2(0.001), vec2(0.999))).rgb;
                float edge = 1.0 - smoothstep(0.36, 0.49, extent);
                float edgeLight = edge * sin(3.14159265 * t) * (1.0 - t);
                shard = mix(shard, matugenTertiary.rgb, edgeLight * 0.42);
                bestAlpha = alpha;
                bestShard = shard;
            }
        }
    }

    fragColor = vec4(mix(newColor.rgb, bestShard, bestAlpha), newColor.a)
        * qt_Opacity;
}
