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

const float PI = 3.14159265359;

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

float luminance(vec3 color) {
    return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

float destinationOutline(vec2 uv) {
    vec2 texel = 1.35 / max(resolution, vec2(1.0));
    float center = luminance(texture(toSource, uv).rgb);
    float left = luminance(texture(toSource,
        clamp(uv - vec2(texel.x, 0.0), 0.0, 1.0)).rgb);
    float right = luminance(texture(toSource,
        clamp(uv + vec2(texel.x, 0.0), 0.0, 1.0)).rgb);
    float up = luminance(texture(toSource,
        clamp(uv - vec2(0.0, texel.y), 0.0, 1.0)).rgb);
    float down = luminance(texture(toSource,
        clamp(uv + vec2(0.0, texel.y), 0.0, 1.0)).rgb);

    float edges = smoothstep(0.035, 0.17,
        length(vec2(right - left, down - up)) * 2.8);
    float contourPhase = fract(center * 13.0);
    float contourDistance = min(contourPhase, 1.0 - contourPhase);
    float contours = 1.0 - smoothstep(0.018, 0.060, contourDistance);
    return clamp(max(edges, contours * 0.28), 0.0, 1.0);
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

    // Phase 1: scan the next image's edges and contours onto the current image.
    float sketchProgress = smootherstep01(rawProgress / 0.30);
    float sketchFront = mix(-0.08, 1.08, sketchProgress);
    float sketchAA = 1.5 / max(resolution.x, 1.0);
    float sketchSweep = 1.0 - smoothstep(
        sketchFront - sketchAA, sketchFront + sketchAA, uv.x
    );
    float outline = destinationOutline(uv);
    float outlineEnvelope = 1.0 - smoothstep(0.28, 0.42, rawProgress);
    float outlineAmount = outline * sketchSweep * outlineEnvelope;

    vec3 sketchedColor = mix(
        oldColor.rgb, matugenPrimary.rgb, outlineAmount * 0.92
    );
    float drawingEdge = exp(-abs(uv.x - sketchFront)
        * max(resolution.x, 1.0) * 0.035) * outlineEnvelope;
    sketchedColor += matugenPrimary.rgb * drawingEdge * 0.10;

    // Phase 2: reveal the destination through a moving topographic height field.
    float revealProgress = smootherstep01(
        clamp((rawProgress - 0.30) / 0.70, 0.0, 1.0)
    );
    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 point = uv * vec2(aspect, 1.0);

    float height = fbm(point * 3.8
        + vec2(revealProgress * 0.14, -revealProgress * 0.10));
    height += (fbm(point * 8.5
        - vec2(revealProgress * 0.3, revealProgress * 0.2)) - 0.35) * 0.12;

    float threshold = mix(-0.08, 1.08, revealProgress);
    float reveal = smoothstep(height - 0.065, height + 0.065, threshold);
    vec3 color = mix(sketchedColor, newColor.rgb, reveal);

    float contourPhase = fract(height * 15.0);
    float contourDistance = min(contourPhase, 1.0 - contourPhase);
    float contour = 1.0 - smoothstep(0.018, 0.060, contourDistance);
    float envelope = sin(PI * revealProgress);
    float front = exp(-abs(height - threshold) * 38.0) * envelope;
    vec3 contourColor = mix(matugenPrimary.rgb, matugenTertiary.rgb,
        contourPhase);
    float contourAlpha = contour * (0.055 + front * 0.30) * envelope;

    color = mix(color, contourColor, contourAlpha);
    color += matugenOnSurface.rgb * front * 0.08;

    fragColor = vec4(color, mix(oldColor.a, newColor.a, reveal)) * qt_Opacity;
}
