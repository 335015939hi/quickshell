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
    float randomSeed;
};

layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);

    if (p <= 0.0) {
        fragColor = texture(fromSource, uv) * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = texture(toSource, uv) * qt_Opacity;
        return;
    }

    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 centered = (uv - 0.5) * vec2(aspect, 1.0);
    float angle = fract(randomSeed) * 6.28318530718;
    vec2 direction = vec2(cos(angle), sin(angle));
    float projectionExtent = 0.5 * (
        abs(direction.x) * aspect + abs(direction.y)
    );
    float axis = dot(centered, direction) / max(projectionExtent, 0.001);
    float front = mix(-1.08, 1.08, p);
    float distanceToFront = axis - front;
    float reveal = 1.0 - smoothstep(-0.025, 0.025, distanceToFront);

    vec2 chromaticOffset = direction
        * vec2(1.0 / max(aspect, 0.1), 1.0)
        * (0.012 * sin(3.14159265 * p));

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);
    newColor.r = texture(toSource, clamp(uv + chromaticOffset, 0.0, 1.0)).r;
    newColor.b = texture(toSource, clamp(uv - chromaticOffset, 0.0, 1.0)).b;

    float edge = exp(-abs(distanceToFront) * 50.0) * sin(3.14159265 * p);
    newColor.rgb = mix(newColor.rgb, matugenTertiary.rgb, edge * 0.24);

    fragColor = mix(oldColor, newColor, reveal) * qt_Opacity;
}
