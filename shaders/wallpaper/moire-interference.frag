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

    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 point = (uv - 0.5) * vec2(aspect, 1.0);

    vec2 directionA = normalize(vec2(1.0, 0.18));
    vec2 directionB = normalize(vec2(0.999, 0.205));
    float phaseA = dot(point, directionA) * 92.0 + p * 7.0;
    float phaseB = dot(point, directionB) * 92.0 - p * 5.6;

    float interference = 0.5 + 0.5 * sin(phaseA) * sin(phaseB);
    float threshold = mix(-0.12, 1.12, smootherstep01(p));
    float reveal = smoothstep(interference - 0.075, interference + 0.075, threshold);

    vec4 oldColor = fromAt(uv);
    vec4 newColor = toAt(uv);
    vec4 result = mix(oldColor, newColor, reveal);

    float movingBands = exp(-abs(interference - threshold) * 24.0) * sin(PI * p);
    result.rgb += matugenTertiary.rgb * movingBands * 0.12;
    result.rgb += matugenOnSurface.rgb * movingBands * 0.035;

    fragColor = result * qt_Opacity;
}
