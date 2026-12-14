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

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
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
        p = p * 2.03 + 17.1;
        amplitude *= 0.5;
    }
    return value;
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);
    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);

    if (p <= 0.0) {
        fragColor = oldColor * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = newColor * qt_Opacity;
        return;
    }

    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 point = uv * vec2(aspect, 1.0);
    float height = fbm(point * 3.8 + vec2(p * 0.18, -p * 0.12));
    height += (fbm(point * 8.5 - vec2(p * 0.3, p * 0.2)) - 0.35) * 0.12;

    float reveal = smoothstep(height - 0.028, height + 0.028, p);
    vec3 color = mix(oldColor.rgb, newColor.rgb, reveal);

    // Elevation contours and a brighter line at the moving terrain boundary.
    float contourPhase = fract(height * 15.0);
    float contourDistance = min(contourPhase, 1.0 - contourPhase);
    float contour = 1.0 - smoothstep(0.018, 0.055, contourDistance);
    float front = exp(-abs(height - p) * 58.0) * sin(3.14159265 * p);
    vec3 contourColor = mix(matugenPrimary.rgb, matugenTertiary.rgb, contourPhase);
    float contourAlpha = contour * (0.07 + front * 0.32) * sin(3.14159265 * p);
    color = mix(color, contourColor, contourAlpha);
    color += matugenOnSurface.rgb * front * 0.10;

    fragColor = vec4(color, mix(oldColor.a, newColor.a, reveal)) * qt_Opacity;
}
