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
    float aspect = resolution.x / max(resolution.y, 1.0);
    float t = smootherstep01(progress);

    vec2 centered = (uv - 0.5) * vec2(aspect, 1.0);
    float radius = length(centered);
    float angle = atan(centered.y, centered.x);
    float sector = 2.0 * PI / 6.0;

    // Rotate the kaleidoscope continuously in one seeded direction.
    float direction = hash21(vec2(randomSeed * 311.7, 17.9)) < 0.5
        ? -1.0 : 1.0;
    float foldRotation = direction * t * sector;
    float mirroredAngle = abs(
        mod(angle + PI + foldRotation, sector) - sector * 0.5
    );

    vec2 kaleidoscopeUv = 0.5
        + vec2(cos(mirroredAngle), sin(mirroredAngle))
        * radius / max(aspect, 0.5);
    kaleidoscopeUv = clamp(kaleidoscopeUv, vec2(0.0), vec2(1.0));

    // Gradually fold the image while the fold orientation keeps rotating.
    // Both source images share this exact mapping and rotation direction.
    vec2 sharedUv = mix(uv, kaleidoscopeUv, t);
    vec4 oldColor = texture(fromSource, sharedUv);
    vec4 newColor = texture(toSource, sharedUv);
    vec4 movingComposite = mix(oldColor, newColor, t);

    // Reveal the untransformed incoming image instead of unwinding the fold.
    float settle = smootherstep01((t - 0.88) / 0.12);
    vec4 finalColor = mix(
        movingComposite,
        texture(toSource, uv),
        settle
    );

    fragColor = finalColor * qt_Opacity;
}
