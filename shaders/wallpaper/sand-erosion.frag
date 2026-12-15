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

float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);

    if (p <= 0.0) {
        fragColor = fromAt(uv) * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = toAt(uv) * qt_Opacity;
        return;
    }

    float macroNoise = fbm(vec2(uv.y * 5.2, uv.x * 2.8 - p * 1.7));
    float windRipple = sin(uv.y * 43.0 + macroNoise * 8.0 + p * 9.0) * 0.012
        + sin(uv.y * 13.0 - p * 5.0) * 0.018;
    float front = mix(-0.13, 1.13, smootherstep01(p))
        + (macroNoise - 0.5) * 0.105 + windRipple;

    // The wind carries the erosion front left-to-right, exposing the new image behind it.
    float distanceToFront = uv.x - front;
    float reveal = 1.0 - smoothstep(-0.018, 0.018, distanceToFront);

    vec4 oldColor = fromAt(uv);
    vec4 newColor = toAt(uv);

    float sandEnvelope = exp(-max(distanceToFront, 0.0) * 18.0)
        * (1.0 - smoothstep(-0.04, 0.12, -distanceToFront));
    float erosion = exp(-max(distanceToFront, 0.0) * 13.0)
        * (1.0 - smoothstep(0.0, 0.20, max(distanceToFront, 0.0)));

    vec3 sandColor = mix(vec3(0.72, 0.53, 0.31), matugenTertiary.rgb, 0.22);
    vec3 erodedOld = mix(oldColor.rgb, sandColor, erosion * 0.43);

    vec2 grainCell = floor(uv * resolution / 2.4);
    float grainRandom = hash21(grainCell + vec2(floor(p * 47.0), 19.7));
    float grains = step(0.79, grainRandom) * sandEnvelope;
    float fineGrain = noise21(uv * resolution * 0.33 + p * 11.0);

    erodedOld += sandColor * grains * 0.38;
    erodedOld += (fineGrain - 0.5) * sandEnvelope * 0.075;

    vec3 result = mix(erodedOld, newColor.rgb, reveal);

    // A moving dune ridge and wind-blown grains sit along the eroding boundary.
    float ridge = exp(-abs(distanceToFront) * 62.0) * sin(PI * p);
    float crest = exp(-abs(distanceToFront - 0.018) * 38.0)
        * sin(PI * p);
    result = mix(result, sandColor, ridge * 0.34 * (1.0 - reveal * 0.35));
    result += matugenOnSurface.rgb * crest * 0.10;

    float streakNoise = fbm(vec2(uv.y * 75.0, uv.x * 10.0 + p * 4.0));
    float windStreaks = smoothstep(0.74, 0.91, streakNoise)
        * sandEnvelope * sin(PI * p);
    result += sandColor * windStreaks * 0.16;

    fragColor = vec4(result, mix(oldColor.a, newColor.a, reveal)) * qt_Opacity;
}
