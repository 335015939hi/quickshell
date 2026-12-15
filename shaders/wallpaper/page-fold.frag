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
    vec2 point = uv * vec2(aspect, 1.0);
    vec2 foldAxis = normalize(vec2(1.0, 0.34));
    vec2 axisUv = foldAxis / vec2(aspect, 1.0);

    float coordinate = dot(point, foldAxis);
    float maximum = dot(vec2(aspect, 1.0), foldAxis);
    float foldPosition = mix(-0.12, maximum + 0.12, smootherstep01(p));
    float distanceToFold = coordinate - foldPosition;
    float halfWidth = 0.075 * min(aspect, 1.0) + 0.012;

    float foldAmount = clamp(distanceToFold / halfWidth, -1.0, 1.0);
    float angle = foldAmount * 0.5 * PI;
    float compression = cos(angle);
    float foldEnvelope = exp(-abs(distanceToFold) / max(halfWidth * 0.8, 0.001));
    float displacement = sin(angle) * halfWidth * 0.23 * foldEnvelope;
    vec2 foldedUv = clamp(uv + axisUv * displacement, vec2(0.001), vec2(0.999));

    vec4 oldPage = fromAt(foldedUv);
    vec4 newPage = toAt(uv);
    float oldCoverage = smoothstep(-halfWidth, halfWidth, distanceToFold);

    float faceLight = mix(1.0, 0.76 + 0.24 * abs(compression), foldEnvelope);
    oldPage.rgb *= faceLight;

    float crease = exp(-abs(distanceToFold) * 85.0) * sin(PI * p);
    float creaseShadow = exp(-abs(distanceToFold - halfWidth * 0.35) * 42.0)
        * sin(PI * p) * 0.12;
    oldPage.rgb += matugenOnSurface.rgb * crease * 0.20;
    oldPage.rgb *= 1.0 - creaseShadow;

    vec4 result = mix(newPage, oldPage, oldCoverage);
    fragColor = result * qt_Opacity;
}
