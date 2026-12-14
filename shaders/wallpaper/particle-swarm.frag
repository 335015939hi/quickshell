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
    vec2 point = uv * vec2(aspect, 1.0);
    float field = fbm(point * 6.5 + vec2(p * 1.2, -p * 0.75));
    float threshold = mix(-0.14, 1.14, p);
    float reveal = smoothstep(field - 0.14, field + 0.14, threshold);
    vec3 color = mix(oldColor.rgb, newColor.rgb, reveal);

    // Particles emerge gradually, remain visible through the middle, and
    // disperse with a matching ease-out rather than disappearing in a burst.
    float particleIn = smootherstep01(p / 0.42);
    float particleOut = 1.0 - smootherstep01((p - 0.62) / 0.38);
    float particleEnvelope = particleIn * particleOut;

    vec2 grid = max(floor(resolution / 64.0), vec2(8.0));
    vec2 baseCell = floor(uv * grid);
    float radius = mix(0.34, 0.13, smootherstep01(p));
    float bestAlpha = 0.0;
    vec3 particleColor = vec3(0.0);

    // Each source cell emits one image-colored particle.
    for (int y = -2; y <= 2; ++y) {
        for (int x = -2; x <= 2; ++x) {
            vec2 cell = baseCell + vec2(float(x), float(y));
            vec2 sourceUv = (cell + vec2(0.5)) / grid;
            if (sourceUv.x < 0.0 || sourceUv.y < 0.0
                || sourceUv.x > 1.0 || sourceUv.y > 1.0)
                continue;

            float seed = hash21(cell);
            vec2 randomVector = vec2(
                hash21(cell + vec2(13.7)),
                hash21(cell + vec2(41.3))
            ) - 0.5;
            vec2 radial = (sourceUv - vec2(0.5)) * vec2(aspect, 1.0);
            vec2 outward = normalize(radial + randomVector * 0.55
                + vec2(0.0001, 0.0));
            vec2 tangent = vec2(-outward.y, outward.x);
            float swirl = sin(seed * 6.2831853 + p * 5.5);

            vec2 drift = vec2(outward.x / max(aspect, 0.001), outward.y)
                * (0.025 + seed * 0.035) * p;
            drift += vec2(tangent.x / max(aspect, 0.001), tangent.y)
                * (0.008 * swirl * p);

            vec2 particleCenter = sourceUv + drift;
            float distanceToParticle = length((uv - particleCenter) * grid);
            float dotMask = 1.0 - smootherstep01(distanceToParticle / radius);
            float alpha = dotMask * particleEnvelope;

            if (alpha > bestAlpha) {
                bestAlpha = alpha;
                particleColor = texture(fromSource, sourceUv).rgb;
            }
        }
    }

    particleColor = mix(particleColor, matugenPrimary.rgb, 0.16);
    color = mix(color, particleColor, bestAlpha * 0.94);
    fragColor = vec4(color, mix(oldColor.a, newColor.a, reveal)) * qt_Opacity;
}
