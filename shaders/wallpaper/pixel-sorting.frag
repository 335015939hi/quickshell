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

float luminance(vec3 color) {
    return dot(color, vec3(0.2126, 0.7152, 0.0722));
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

    float row = floor(uv.y * max(resolution.y, 1.0) / 5.0);
    float rowSeed = hash21(vec2(row, 17.3));
    float threshold = 0.26 + rowSeed * 0.48;
    float envelope = sin(PI * p);

    vec4 original = fromAt(uv);
    float brightness = luminance(original.rgb);
    float sortable = smoothstep(threshold - 0.13, threshold + 0.13, brightness);

    float direction = hash21(vec2(row, 91.7)) < 0.5 ? -1.0 : 1.0;
    float displacement = (brightness - threshold) * direction
        * 0.36 * sortable * envelope;
    vec2 sortedUv = clamp(uv + vec2(displacement, 0.0), vec2(0.001), vec2(0.999));
    vec4 sortedOld = fromAt(sortedUv);

    vec2 incomingUv = clamp(
        uv - vec2(displacement * 0.24, 0.0),
        vec2(0.001), vec2(0.999)
    );
    vec4 incoming = toAt(incomingUv);

    float revealPhase = p + (brightness - 0.5) * 0.62 * envelope
        + (rowSeed - 0.5) * 0.18 * envelope;
    float reveal = smoothstep(0.02, 0.98, revealPhase);

    vec4 result = mix(sortedOld, incoming, reveal);
    float streak = smoothstep(0.018, 0.11, abs(displacement)) * envelope;
    result.rgb += matugenSecondary.rgb * streak * 0.075;

    fragColor = result * qt_Opacity;
}
