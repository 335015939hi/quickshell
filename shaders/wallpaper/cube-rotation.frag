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

    float angle = smootherstep01(p) * 0.5 * PI;
    float c = cos(angle);
    float s = sin(angle);
    float x = uv.x - 0.5;

    // The outgoing front face rotates away while the adjacent destination
    // face rotates into view. Their projected edges meet at this seam.
    float seam = 0.5 * c - 0.5 * s;
    vec4 faceColor;
    float faceLight;

    if (x <= seam || s < 0.0001) {
        float localX = (x + 0.5 * s) / max(c, 0.0001);
        vec2 faceUv = vec2(localX + 0.5, uv.y);
        faceColor = fromAt(faceUv);
        faceLight = 0.72 + 0.28 * c;
    } else {
        float depthAxis = (0.5 * c - x) / max(s, 0.0001);
        vec2 faceUv = vec2(0.5 - depthAxis, uv.y);
        faceColor = toAt(faceUv);
        faceLight = 0.72 + 0.28 * s;
    }

    float seamShadow = exp(-abs(x - seam) * 150.0) * 0.22;
    float bevel = exp(-abs(x - seam) * 38.0) * 0.035;
    faceColor.rgb *= faceLight * (1.0 - seamShadow);
    faceColor.rgb += matugenOnSurface.rgb * bevel;

    fragColor = faceColor * qt_Opacity;
}
