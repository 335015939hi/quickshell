#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    vec2 resolution;
    vec4 matugenPrimary;
    vec4 matugenSecondary;
    vec4 matugenTertiary;
    vec4 matugenSurface;
    vec4 matugenOnSurface;
};
layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;
float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + vec2(45.32));
    return fract(p.x * p.y);
}
float noise21(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}
float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 4; ++i) {
        value += noise21(p) * amplitude;
        p = p * 2.03 + vec2(17.1);
        amplitude *= 0.5;
    }
    return value;
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float rawProgress = clamp(progress, 0.0, 1.0);
    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);

    if (rawProgress <= 0.0) {
        fragColor = oldColor * qt_Opacity;
        return;
    }
    if (rawProgress >= 1.0) {
        fragColor = newColor * qt_Opacity;
        return;
    }

    float p = smootherstep01(rawProgress);
    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 point = uv * vec2(aspect, 1.0);
    vec2 drift = vec2(p * 1.7, -p * 1.05);

    float broadSmoke = fbm(point * 3.4 + drift);
    float fineSmoke = fbm(point * 7.2 - drift * 1.35 + 9.1);
    float field = clamp(broadSmoke * 0.72 + fineSmoke * 0.28, 0.0, 1.0);

    // The threshold starts below and finishes above the complete noise range,
    // so the transition eases in and out instead of clipping at either end.
    float threshold = mix(-0.12, 1.12, p);
    float reveal = smoothstep(field - 0.115, field + 0.115, threshold);
    vec3 color = mix(oldColor.rgb, newColor.rgb, reveal);

    float front = exp(-abs(field - threshold) * 22.0)
        * sin(3.14159265 * p);
    float wisps = fbm(point * 12.0 + vec2(-p * 3.0, p * 2.1));
    vec3 smokeColor = mix(matugenSurface.rgb, matugenSecondary.rgb,
        smoothstep(0.25, 0.78, wisps));
    float smokeAlpha = front
        * (0.10 + 0.25 * smoothstep(0.25, 0.8, wisps));
    color = mix(color, smokeColor, smokeAlpha);

    fragColor = vec4(color, mix(oldColor.a, newColor.a, reveal)) * qt_Opacity;
}
