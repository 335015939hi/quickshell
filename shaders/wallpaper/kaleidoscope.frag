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

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float aspect = resolution.x / max(resolution.y, 1.0);
    float t = smootherstep01(progress);

    vec2 centered = (uv - 0.5) * vec2(aspect, 1.0);
    float radius = length(centered);
    float angle = atan(centered.y, centered.x);
    float sector = 2.0 * PI / 6.0;
    float mirroredAngle = abs(mod(angle + PI, sector) - sector * 0.5);
    vec2 kaleidoscopeUv = 0.5
        + vec2(cos(mirroredAngle), sin(mirroredAngle))
        * radius / max(aspect, 0.5);
    kaleidoscopeUv = clamp(kaleidoscopeUv, vec2(0.0), vec2(1.0));

    // The outgoing image folds into the kaleidoscope as it fades away.
    // The incoming image starts folded and unfolds into its normal view.
    vec2 oldUv = mix(uv, kaleidoscopeUv, t);
    vec2 newUv = mix(kaleidoscopeUv, uv, t);

    vec4 oldColor = texture(fromSource, oldUv);
    vec4 newColor = texture(toSource, newUv);
    fragColor = mix(oldColor, newColor, t) * qt_Opacity;
}
