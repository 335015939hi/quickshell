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
    vec4 matugenPrimaryContainer;
    vec4 matugenOnPrimaryContainer;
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

vec4 oldImage(vec2 uv) {
    return texture(fromSource, cropUv(uv, fromImageSize));
}

vec4 newImage(vec2 uv) {
    return texture(toSource, cropUv(uv, toImageSize));
}

float luminance(vec3 color) {
    return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

float oldLuminance(vec2 uv) {
    return luminance(oldImage(uv).rgb);
}

float newLuminance(vec2 uv) {
    return luminance(newImage(uv).rgb);
}

float blueprintLine(float center, float left, float right, float up, float down) {
    vec2 gradient = vec2(right - left, down - up);
    float edges = smoothstep(0.035, 0.17, length(gradient) * 2.8);

    float contourPhase = fract(center * 11.0);
    float contourDistance = min(contourPhase, 1.0 - contourPhase);
    float contours = 1.0 - smoothstep(0.025, 0.075, contourDistance);

    return clamp(max(edges, contours * 0.30), 0.0, 1.0);
}

float oldBlueprintLine(vec2 uv, vec2 texel) {
    float center = oldLuminance(uv);
    return blueprintLine(
        center,
        oldLuminance(uv - vec2(texel.x, 0.0)),
        oldLuminance(uv + vec2(texel.x, 0.0)),
        oldLuminance(uv - vec2(0.0, texel.y)),
        oldLuminance(uv + vec2(0.0, texel.y))
    );
}

float newBlueprintLine(vec2 uv, vec2 texel) {
    float center = newLuminance(uv);
    return blueprintLine(
        center,
        newLuminance(uv - vec2(texel.x, 0.0)),
        newLuminance(uv + vec2(texel.x, 0.0)),
        newLuminance(uv - vec2(0.0, texel.y)),
        newLuminance(uv + vec2(0.0, texel.y))
    );
}

// Estimate a local old-to-new displacement using a small Lucas-Kanade
// optical-flow window. Derivatives are measured in screen pixels, so the
// returned flow is also in pixels before it is converted to UV coordinates.
void accumulateFlowSample(
    vec2 sampleUv,
    inout float a11,
    inout float a12,
    inout float a22,
    inout float b1,
    inout float b2
) {
    float oldValue = oldLuminance(sampleUv);
    float newValue = newLuminance(sampleUv);

    vec2 gradient = vec2(dFdx(newValue), dFdy(newValue));
    float difference = oldValue - newValue;

    a11 += gradient.x * gradient.x;
    a12 += gradient.x * gradient.y;
    a22 += gradient.y * gradient.y;

    b1 += gradient.x * difference;
    b2 += gradient.y * difference;
}

vec2 estimateFlow(vec2 uv) {
    float a11 = 0.0;
    float a12 = 0.0;
    float a22 = 0.0;
    float b1 = 0.0;
    float b2 = 0.0;

    // Five-point patch aggregation stabilizes the estimate and reduces
    // the aperture problem compared with moving each contour along its
    // own gradient independently.
    vec2 patchStep = 3.0 / max(resolution, vec2(1.0));

    accumulateFlowSample(uv, a11, a12, a22, b1, b2);
    accumulateFlowSample(uv + vec2(patchStep.x, 0.0), a11, a12, a22, b1, b2);
    accumulateFlowSample(uv - vec2(patchStep.x, 0.0), a11, a12, a22, b1, b2);
    accumulateFlowSample(uv + vec2(0.0, patchStep.y), a11, a12, a22, b1, b2);
    accumulateFlowSample(uv - vec2(0.0, patchStep.y), a11, a12, a22, b1, b2);

    float trace = a11 + a22;
    float regularization = 0.00002;
    float determinant = a11 * a22 - a12 * a12
        + regularization * trace
        + regularization * regularization;

    vec2 flowPixels = vec2(
        (b1 * a22 - b2 * a12) / determinant,
        (a11 * b2 - a12 * b1) / determinant
    );

    // Flat areas do not contain enough information for optical flow.
    // Keep those stable rather than amplifying numerical noise.
    float confidence = smoothstep(0.00001, 0.00035, trace);
    flowPixels *= confidence;

    float maximumFlow = min(min(resolution.x, resolution.y) * 0.085, 120.0);
    float flowLength = length(flowPixels);
    if (flowLength > maximumFlow)
        flowPixels *= maximumFlow / max(flowLength, 0.001);

    return flowPixels / max(resolution, vec2(1.0));
}

vec3 blueprintColor(float lineAmount) {
    return mix(
        matugenPrimaryContainer.rgb,
        matugenOnPrimaryContainer.rgb,
        lineAmount
    );
}

float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);

    vec4 oldColor = oldImage(uv);
    vec4 newColor = newImage(uv);

    if (p <= 0.0) {
        fragColor = oldColor * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = newColor * qt_Opacity;
        return;
    }

    vec2 texel = 1.25 / max(resolution, vec2(1.0));
    vec3 result;

    // Phase 1: develop the current wallpaper into its blueprint.
    if (p < 0.30) {
        float phase = smootherstep01(p / 0.30);
        float lines = oldBlueprintLine(uv, texel);
        vec3 oldBlueprint = blueprintColor(lines);
        result = mix(oldColor.rgb, oldBlueprint, phase);
    }
    // Phase 2: transport the old drawing toward the new drawing.
    else if (p < 0.70) {
        float phase = smootherstep01((p - 0.30) / 0.40);
        vec2 flow = estimateFlow(uv);

        // Both drawings are sampled in the same moving coordinate frame:
        // the old lines travel forward, while the new lines travel backward.
        // This makes matching contours meet and deform into one another,
        // rather than simply fading at fixed screen coordinates.
        vec2 oldUv = clamp(uv - flow * phase, vec2(0.001), vec2(0.999));
        vec2 newUv = clamp(uv + flow * (1.0 - phase), vec2(0.001), vec2(0.999));

        float oldLines = oldBlueprintLine(oldUv, texel);
        float newLines = newBlueprintLine(newUv, texel);
        float morphLines = mix(oldLines, newLines, phase);

        result = blueprintColor(morphLines);
    }
    // Phase 3: resolve the transported new blueprint into the full-color image.
    else {
        float phase = smootherstep01((p - 0.70) / 0.30);
        float lines = newBlueprintLine(uv, texel);
        vec3 newBlueprint = blueprintColor(lines);
        result = mix(newBlueprint, newColor.rgb, phase);
    }

    float alpha = mix(oldColor.a, newColor.a, p);
    fragColor = vec4(result, alpha) * qt_Opacity;
}
