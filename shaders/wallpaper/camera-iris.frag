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
    float angle = atan(point.y, point.x) + p * 0.28;
    const float blades = 7.0;
    float sector = 2.0 * PI / blades;
    float localAngle = mod(angle + 0.5 * sector, sector) - 0.5 * sector;

    float polygonRadius = 0.5 * length(vec2(aspect, 1.0)) * cos(PI / blades)
        / max(cos(localAngle), 0.12);
    float radialDistance = length(point);
    float opening = polygonRadius * smootherstep01(p);
    float edge = radialDistance - opening;
    float reveal = 1.0 - smoothstep(-0.012, 0.012, edge);

    vec4 oldColor = fromAt(uv);
    vec4 newColor = toAt(uv);
    vec4 result = mix(oldColor, newColor, reveal);

    float edgeBand = exp(-abs(edge) * 95.0) * sin(PI * p);
    float bladeSeam = 1.0 - smoothstep(0.0, 0.025, abs(localAngle));
    float bladeShade = bladeSeam * edgeBand * 0.17;
    float bladeGlint = edgeBand * (1.0 - bladeSeam) * 0.12;

    result.rgb *= 1.0 - bladeShade;
    result.rgb += matugenOnSurface.rgb * bladeGlint;
    result.rgb += matugenTertiary.rgb * bladeSeam * edgeBand * 0.08;

    fragColor = result * qt_Opacity;
}
