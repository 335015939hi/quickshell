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
    float p = clamp(progress, 0.0, 1.0);

    if (p <= 0.0) {
        fragColor = fromAt(uv) * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = toAt(uv) * qt_Opacity;
        return;
    }

    const float columns = 24.0;
    float column = floor(uv.x * columns);
    vec2 seedOffset = vec2(randomSeed * 73.1, randomSeed * 41.7);
    float delay = hash21(vec2(column, 23.7) + seedOffset) * 0.38;
    float localProgress = smootherstep01(
        clamp((p - delay) / max(1.0 - delay, 0.001), 0.0, 1.0)
    );

    float columnRandom = hash21(vec2(column, 4.1) + seedOffset);
    float fallDistance = localProgress * localProgress * mix(1.05, 1.65, columnRandom);
    float swing = sin(localProgress * PI) * (columnRandom - 0.5) * 0.045;
    vec2 oldUv = uv - vec2(swing, fallDistance);

    float edgeSoftness = 1.5 / max(resolution.y, 1.0);
    float oldCoverage = smoothstep(
        fallDistance - edgeSoftness,
        fallDistance + edgeSoftness,
        uv.y
    );

    vec4 oldColor = fromAt(clamp(oldUv, vec2(0.001), vec2(0.999)));
    vec4 newColor = toAt(uv);
    vec4 result = mix(newColor, oldColor, oldCoverage);

    float fallingEdge = exp(-abs(uv.y - fallDistance) * 95.0)
        * oldCoverage * (1.0 - localProgress * 0.15);
    float columnEdge = min(fract(uv.x * columns), 1.0 - fract(uv.x * columns));
    float stripShadow = (1.0 - smoothstep(0.0, 0.018, columnEdge))
        * sin(PI * localProgress) * 0.09;

    result.rgb *= 1.0 - stripShadow;
    result.rgb -= matugenSurface.rgb * fallingEdge * 0.12;
    result.rgb += matugenOnSurface.rgb * fallingEdge * 0.07;

    fragColor = result * qt_Opacity;
}
