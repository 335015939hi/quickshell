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
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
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

float luminance(vec3 color) {
    return dot(color, vec3(0.2126, 0.7152, 0.0722));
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

    // Outgoing-image luminance determines which old regions are replaced first.
    vec2 seedOffset = vec2(randomSeed * 83.1, randomSeed * 197.7);
    float organicNoise = fbm(uv * resolution / 95.0 + seedOffset) - 0.5;
    float score = luminance(oldColor.rgb) + organicNoise * 0.18;

    // A descending threshold reveals the brightest old-image regions first.
    float threshold = mix(1.10, -0.10, p);
    float mask = smoothstep(threshold - 0.115, threshold + 0.115, score);
    fragColor = mix(oldColor, newColor, clamp(mask, 0.0, 1.0)) * qt_Opacity;
}
