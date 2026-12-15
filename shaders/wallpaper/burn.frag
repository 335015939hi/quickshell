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

float noise21(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

float fbm(vec2 p) {
    float value = 0.0, amplitude = 0.5;
    for (int i = 0; i < 4; ++i) {
        value += noise21(p) * amplitude;
        p = p * 2.03 + 17.1;
        amplitude *= 0.5;
    }
    return value;
}

vec2 rotate2d(vec2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat2(c, -s, s, c) * p;
}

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
    vec2 perpendicular = vec2(-direction.y, direction.x);
    float projectionExtent = 0.5 * (
        abs(direction.x) * aspect + abs(direction.y)
    );

    float axis = dot(centered, direction) / max(projectionExtent, 0.001);
    float crossAxis = dot(centered, perpendicular) / max(projectionExtent, 0.001);
    vec2 noisePoint = rotate2d(centered, angle) * 5.0
        + vec2(randomSeed * 37.1, randomSeed * 71.3);
    float noise = fbm(noisePoint);
    float field = axis + (noise - 0.5) * 0.34 + crossAxis * 0.12;

    float front = mix(-1.28, 1.28, p);
    float distanceToFront = front - field;
    float reveal = smoothstep(-0.025, 0.035, distanceToFront);

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);

    float ember = (1.0 - smoothstep(0.0, 0.12, abs(distanceToFront)))
        * (1.0 - p) * sin(3.14159265 * p);
    vec3 emberColor = mix(matugenTertiary.rgb, matugenPrimary.rgb, noise);
    newColor.rgb = mix(newColor.rgb, emberColor, ember * 0.82);

    fragColor = mix(oldColor, newColor, reveal) * qt_Opacity;
}
