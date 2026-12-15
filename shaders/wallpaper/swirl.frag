#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float randomSeed;
    vec2 resolution;
    vec4 matugenPrimary;
    vec4 matugenSecondary;
    vec4 matugenTertiary;
    vec4 matugenSurface;
    vec4 matugenOnSurface;
};

layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;

const float PI = 3.14159265359;

float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

vec2 rotate2d(vec2 point, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat2(c, -s, s, c) * point;
}

vec2 swirlUv(vec2 uv, float amount) {
    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 centered = (uv - 0.5) * vec2(aspect, 1.0);
    float radius = length(centered);
    float falloff = 1.0 - smoothstep(0.0, 0.78, radius);
    float angle = amount * falloff;

    // Rotate in aspect-corrected space so the swirl stays circular.
    vec2 warped = rotate2d(centered, angle);
    warped.x /= max(aspect, 0.0001);
    return clamp(warped + 0.5, vec2(0.0), vec2(1.0));
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float t = smootherstep01(progress);

    // Both wallpapers take part: the outgoing image winds into the swirl
    // while the incoming image unwinds out of it. smootherstep eases both
    // the beginning and the end, avoiding a sudden angular kick.
    float oldAmount = t * 5.2;
    float newAmount = (1.0 - t) * 5.2;

    vec4 oldColor = texture(fromSource, swirlUv(uv, oldAmount));
    vec4 newColor = texture(toSource, swirlUv(uv, newAmount));
    fragColor = mix(oldColor, newColor, t) * qt_Opacity;
}
