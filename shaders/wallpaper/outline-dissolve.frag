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
const float OUTLINE_PHASE_END = 0.36;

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

// Sobel edge detection gives the trace enough detail to finish outlining
// low-contrast shapes as well as strong edges.
float destinationOutline(vec2 uv) {
    vec2 texel = 1.0 / max(resolution, vec2(1.0));

    float tl = luminance(texture(toSource, clamp(uv + texel * vec2(-1.0, -1.0), 0.0, 1.0)).rgb);
    float tc = luminance(texture(toSource, clamp(uv + texel * vec2( 0.0, -1.0), 0.0, 1.0)).rgb);
    float tr = luminance(texture(toSource, clamp(uv + texel * vec2( 1.0, -1.0), 0.0, 1.0)).rgb);
    float ml = luminance(texture(toSource, clamp(uv + texel * vec2(-1.0,  0.0), 0.0, 1.0)).rgb);
    float mr = luminance(texture(toSource, clamp(uv + texel * vec2( 1.0,  0.0), 0.0, 1.0)).rgb);
    float bl = luminance(texture(toSource, clamp(uv + texel * vec2(-1.0,  1.0), 0.0, 1.0)).rgb);
    float bc = luminance(texture(toSource, clamp(uv + texel * vec2( 0.0,  1.0), 0.0, 1.0)).rgb);
    float br = luminance(texture(toSource, clamp(uv + texel * vec2( 1.0,  1.0), 0.0, 1.0)).rgb);

    float gx = -tl - 2.0 * ml - bl + tr + 2.0 * mr + br;
    float gy = -tl - 2.0 * tc - tr + bl + 2.0 * bc + br;
    float strength = length(vec2(gx, gy)) * 0.25;

    // A wide soft threshold suppresses weak sky texture while retaining
    // real edges. fwidth keeps the transition antialiased at the output scale.
    float edgeAA = max(fwidth(strength) * 1.5, 0.008);
    return smoothstep(0.0132 - edgeAA, 0.1485 + edgeAA, strength);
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

    // Sweep in aspect-corrected screen space. The support distance is the
    // exact projection of the viewport corners, so every direction reaches
    // the opposite edge instead of stopping short.
    float aspect = resolution.x / max(resolution.y, 1.0);
    float angle = randomSeed * 2.0 * PI;
    vec2 direction = vec2(cos(angle), sin(angle));
    vec2 screenPoint = (uv - 0.5) * vec2(aspect, 1.0);
    float projectionExtent = 0.5 * (abs(direction.x) * aspect
        + abs(direction.y));
    float sweepPosition = (
        dot(screenPoint, direction) + projectionExtent
    ) / max(2.0 * projectionExtent, 0.0001);

    float outlineProgress = smootherstep01(rawProgress / OUTLINE_PHASE_END);
    float front = mix(-0.025, 1.025, outlineProgress);
    float sweepWidth = 2.0 / max(min(resolution.x, resolution.y), 1.0)
        / max(2.0 * projectionExtent, 0.0001);

    // Explicitly complete the trace at the phase boundary. The following
    // dissolve therefore always starts with the entire destination outline.
    float traced = rawProgress >= OUTLINE_PHASE_END ? 1.0
        : 1.0 - smoothstep(front - sweepWidth, front + sweepWidth, sweepPosition);

    float outline = destinationOutline(uv);
    vec3 sketchedColor = mix(
        oldColor.rgb,
        matugenPrimary.rgb,
        outline * traced * 0.96
    );

    // Phase 2: organic noise dissolve, without topographic contour bands.
    float dissolveProgress = smootherstep01(
        (rawProgress - OUTLINE_PHASE_END) / (1.0 - OUTLINE_PHASE_END)
    );
    vec2 noisePoint = uv * vec2(9.0 * aspect, 9.0)
        + vec2(randomSeed * 31.7, randomSeed * 13.1);
    float dissolveField = fbm(noisePoint);
    float threshold = mix(-0.15, 1.0, dissolveProgress);
    float reveal = smoothstep(
        dissolveField - 0.055, dissolveField + 0.055, threshold
    );

    vec3 color = mix(sketchedColor, newColor.rgb, reveal);
    fragColor = vec4(color, mix(oldColor.a, newColor.a, reveal)) * qt_Opacity;
}
