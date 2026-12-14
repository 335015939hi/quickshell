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

    float height = fbm(point * 3.8 + vec2(p * 0.14, -p * 0.10));
    height += (fbm(point * 8.5 - vec2(p * 0.3, p * 0.2)) - 0.35) * 0.12;

    float threshold = mix(-0.08, 1.08, p);
    float reveal = smoothstep(height - 0.065, height + 0.065, threshold);
    vec3 color = mix(oldColor.rgb, newColor.rgb, reveal);

    // Keep contour lines visible around the moving edge, then fade them
    // smoothly before the last frame becomes the unmodified new wallpaper.
    float contourPhase = fract(height * 15.0);
    float contourDistance = min(contourPhase, 1.0 - contourPhase);
    float contour = 1.0 - smoothstep(0.018, 0.060, contourDistance);
    float envelope = sin(3.14159265 * p);
    float front = exp(-abs(height - threshold) * 38.0) * envelope;
    vec3 contourColor = mix(matugenPrimary.rgb, matugenTertiary.rgb,
        contourPhase);
    float contourAlpha = contour * (0.055 + front * 0.30) * envelope;

    color = mix(color, contourColor, contourAlpha);
    color += matugenOnSurface.rgb * front * 0.08;

    fragColor = vec4(color, mix(oldColor.a, newColor.a, reveal)) * qt_Opacity;
}
