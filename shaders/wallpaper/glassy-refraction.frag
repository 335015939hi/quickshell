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
    float envelope = sin(PI * p);

    float waveA = sin(point.x * 18.0 + point.y * 11.0 + p * 8.0);
    float waveB = cos(point.y * 23.0 - point.x * 7.0 - p * 9.0);
    float waveC = sin((point.x + point.y) * 39.0 + p * 13.0);

    vec2 normal = vec2(waveA + 0.35 * waveC, waveB - 0.25 * waveC);
    float front = uv.x - (p * 1.24 - 0.12)
        + (sin(uv.y * 22.0 + p * 6.0) * 0.022
        + sin(uv.y * 51.0 - p * 8.0) * 0.007) * envelope;

    float reveal = 1.0 - smoothstep(-0.025, 0.025, front);
    float glassBand = (1.0 - smoothstep(0.035, 0.22, abs(front))) * envelope;
    vec2 refraction = normal * (0.012 + glassBand * 0.027) * envelope;

    vec2 oldUv = clamp(uv + refraction, vec2(0.001), vec2(0.999));
    vec2 newUv = clamp(uv - refraction * 0.42, vec2(0.001), vec2(0.999));

    vec4 oldColor = fromAt(oldUv);
    vec4 newColor = toAt(newUv);
    vec4 result = mix(oldColor, newColor, reveal);

    float fresnel = exp(-abs(front) * 42.0) * envelope;
    float caustic = pow(abs(sin(waveA * 2.1 + waveB * 1.7 + waveC)), 7.0)
        * glassBand;
    result.rgb += matugenOnSurface.rgb * fresnel * 0.28;
    result.rgb += matugenSecondary.rgb * caustic * 0.13;
    result.rgb += matugenTertiary.rgb * fresnel * 0.08;

    fragColor = result * qt_Opacity;
}
