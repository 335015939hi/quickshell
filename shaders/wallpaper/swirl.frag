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

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + vec2(45.32));
    return fract(p.x * p.y);
}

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
    vec2 warped = rotate2d(centered, amount * falloff);
    warped.x /= max(aspect, 0.0001);
    return clamp(warped + 0.5, vec2(0.0), vec2(1.0));
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float t = smootherstep01(progress);

    // Choose one rotation direction per transition and keep accumulating it.
    float direction = hash21(vec2(randomSeed * 127.1, 3.7)) < 0.5
        ? -1.0 : 1.0;
    float swirlAmount = direction * t * 5.2;
    vec2 sharedUv = swirlUv(uv, swirlAmount);

    // Both wallpapers use the same continuously rotating coordinates.
    vec4 oldColor = texture(fromSource, sharedUv);
    vec4 newColor = texture(toSource, sharedUv);
    vec4 movingComposite = mix(oldColor, newColor, t);

    // Fade the moving composite into the exact incoming image at the end.
    // This completes the transition without reversing the swirl itself.
    float settle = smootherstep01((t - 0.88) / 0.12);
    vec4 finalColor = mix(
        movingComposite,
        texture(toSource, uv),
        settle
    );

    fragColor = finalColor * qt_Opacity;
}
