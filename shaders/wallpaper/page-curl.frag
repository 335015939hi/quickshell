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
    vec2 pageSize = vec2(aspect, 1.0);
    vec2 point = uv * pageSize;
    vec2 diagonal = normalize(pageSize);
    vec2 diagonalUv = diagonal / pageSize;

    float maximum = dot(pageSize, diagonal);
    float front = mix(-0.10, maximum + 0.10, smootherstep01(p));
    float distanceToFront = dot(point, diagonal) - front;
    float radius = 0.105 * min(aspect, 1.0) + 0.025;

    float curlPosition = clamp(0.5 + distanceToFront / (2.0 * radius), 0.0, 1.0);
    float curlAngle = curlPosition * PI;
    float bend = sin(curlAngle) * radius * 0.62;

    vec2 curledUv = clamp(uv - diagonalUv * bend, vec2(0.001), vec2(0.999));
    vec4 oldPage = fromAt(curledUv);
    vec4 newPage = toAt(uv);

    float pageCoverage = 1.0 - smoothstep(-radius, radius, distanceToFront);
    float faceLight = 0.70 + 0.30 * abs(cos(curlAngle));
    oldPage.rgb *= faceLight;

    float curlBand = exp(-abs(distanceToFront) / max(radius * 0.42, 0.001));
    float highlight = pow(curlBand, 3.0) * (0.20 + 0.16 * sin(curlAngle));
    float shadow = curlBand * 0.14 * smoothstep(0.0, 0.65, curlPosition);

    vec3 pageColor = oldPage.rgb + matugenOnSurface.rgb * highlight;
    pageColor *= 1.0 - shadow;
    pageColor = mix(pageColor, matugenSurface.rgb, curlBand * 0.035);

    vec4 result = mix(newPage, vec4(pageColor, oldPage.a), pageCoverage);
    fragColor = result * qt_Opacity;
}
