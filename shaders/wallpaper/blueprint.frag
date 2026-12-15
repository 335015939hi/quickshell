#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    vec2 resolution;
    vec2 fromImageSize;
    vec2 toImageSize;
    vec4 matugenPrimary;
    vec4 matugenSecondary;
    vec4 matugenTertiary;
    vec4 matugenSurface;
    vec4 matugenOnSurface;
};

layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;

const float PI = 3.14159265359;

vec2 cropUv(vec2 uv, vec2 imageSize) {
    float viewportAspect = resolution.x / max(resolution.y, 1.0);
    float imageAspect = imageSize.x / max(imageSize.y, 1.0);

    if (imageAspect > viewportAspect) {
        float visibleWidth = viewportAspect / imageAspect;
        uv.x = 0.5 + (uv.x - 0.5) * visibleWidth;
    } else {
        float visibleHeight = imageAspect / viewportAspect;
        uv.y = 0.5 + (uv.y - 0.5) * visibleHeight;
    }

    return clamp(uv, vec2(0.001), vec2(0.999));
}

vec4 fromAt(vec2 uv) {
    return texture(fromSource, cropUv(uv, fromImageSize));
}

vec4 toAt(vec2 uv) {
    return texture(toSource, cropUv(uv, toImageSize));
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

float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

float luminance(vec3 color) {
    return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

float gridLine(vec2 pixelPosition, float spacing, float width) {
    vec2 phase = fract(pixelPosition / spacing);
    vec2 distanceToGrid = min(phase, 1.0 - phase);
    float distanceToLine = min(distanceToGrid.x, distanceToGrid.y) * spacing;
    return 1.0 - smoothstep(width, width + 1.0, distanceToLine);
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);

    if (p <= 0.0) {
        fragColor = fromAt(uv) * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = toAt(uv) * qt_Opacity;
        return;
    }

    vec2 texel = 1.5 / max(resolution, vec2(1.0));
    float center = luminance(fromAt(uv).rgb);
    float left = luminance(fromAt(uv - vec2(texel.x, 0.0)).rgb);
    float right = luminance(fromAt(uv + vec2(texel.x, 0.0)).rgb);
    float up = luminance(fromAt(uv - vec2(0.0, texel.y)).rgb);
    float down = luminance(fromAt(uv + vec2(0.0, texel.y)).rgb);

    float gradient = length(vec2(right - left, down - up));
    float edges = smoothstep(0.035, 0.19, gradient * 2.7);

    float contourPhase = fract(center * 17.0);
    float contourDistance = min(contourPhase, 1.0 - contourPhase);
    float contours = 1.0 - smoothstep(0.025, 0.075, contourDistance);

    vec2 pixelPosition = uv * resolution;
    float minorGrid = gridLine(pixelPosition, 32.0, 0.55);
    float majorGrid = gridLine(pixelPosition, 160.0, 1.15);

    vec3 background = vec3(0.018, 0.055, 0.105);
    vec3 blueprintColor = background;
    blueprintColor += matugenPrimary.rgb * minorGrid * 0.11;
    blueprintColor += matugenSecondary.rgb * majorGrid * 0.17;
    blueprintColor = mix(
        blueprintColor,
        matugenOnSurface.rgb,
        clamp(edges * 0.88 + contours * 0.13, 0.0, 1.0)
    );

    // Small registration crosses at major grid intersections.
    vec2 majorCell = fract(pixelPosition / 160.0);
    vec2 crossDistance = min(majorCell, 1.0 - majorCell);
    float verticalArm = (1.0 - smoothstep(0.012, 0.022, crossDistance.x))
        * (1.0 - smoothstep(0.018, 0.075, crossDistance.y));
    float horizontalArm = (1.0 - smoothstep(0.012, 0.022, crossDistance.y))
        * (1.0 - smoothstep(0.018, 0.075, crossDistance.x));
    float crossArm = max(verticalArm, horizontalArm);
    blueprintColor += matugenTertiary.rgb * crossArm * 0.16;

    // First convert the old image into a technical drawing, then draft the new image over it.
    float conversion = smootherstep01(p / 0.34);
    vec3 oldColor = fromAt(uv).rgb;
    vec3 technicalDrawing = mix(oldColor, blueprintColor, conversion);

    float draftingProgress = clamp((p - 0.22) / 0.72, 0.0, 1.0);
    float front = mix(-0.10, 1.10, smootherstep01(draftingProgress));
    float reveal = 1.0 - smoothstep(front - 0.022, front + 0.022, uv.x);
    vec3 result = mix(technicalDrawing, toAt(uv).rgb, reveal);

    float draftingLine = exp(-abs(uv.x - front) * resolution.x * 0.045)
        * sin(PI * p);
    result += matugenOnSurface.rgb * draftingLine * 0.28;

    fragColor = vec4(result, mix(fromAt(uv).a, toAt(uv).a, p)) * qt_Opacity;
}
