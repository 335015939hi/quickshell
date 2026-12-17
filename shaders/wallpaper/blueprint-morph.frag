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

// Match outline-dissolve's edge-detection sampling: operate directly on
// the source textures in normalized UV space. The visible old/new color
// layers still use oldImage()/newImage() for PreserveAspectCrop rendering.
float oldLuminance(vec2 uv) {
    return luminance(texture(fromSource, clamp(uv, vec2(0.0), vec2(1.0))).rgb);
}

float newLuminance(vec2 uv) {
    return luminance(texture(toSource, clamp(uv, vec2(0.0), vec2(1.0))).rgb);
}

float blueprintSampleLuminance(vec2 uv, bool useOldImage) {
    return useOldImage ? oldLuminance(uv) : newLuminance(uv);
}

// Use the same 3x3 Sobel operator and response curve as outline-dissolve.
// Sampling goes through the old/new image helpers so blueprint-morph retains
// its PreserveAspectCrop handling for wallpapers with different dimensions.
float blueprintLine(vec2 uv, bool useOldImage) {
    vec2 texel = 1.0 / max(resolution, vec2(1.0));

    float tl = blueprintSampleLuminance(uv + texel * vec2(-1.0, -1.0), useOldImage);
    float tc = blueprintSampleLuminance(uv + texel * vec2( 0.0, -1.0), useOldImage);
    float tr = blueprintSampleLuminance(uv + texel * vec2( 1.0, -1.0), useOldImage);
    float ml = blueprintSampleLuminance(uv + texel * vec2(-1.0,  0.0), useOldImage);
    float mr = blueprintSampleLuminance(uv + texel * vec2( 1.0,  0.0), useOldImage);
    float bl = blueprintSampleLuminance(uv + texel * vec2(-1.0,  1.0), useOldImage);
    float bc = blueprintSampleLuminance(uv + texel * vec2( 0.0,  1.0), useOldImage);
    float br = blueprintSampleLuminance(uv + texel * vec2( 1.0,  1.0), useOldImage);

    float gx = -tl - 2.0 * ml - bl + tr + 2.0 * mr + br;
    float gy = -tl - 2.0 * tc - tr + bl + 2.0 * bc + br;
    float strength = length(vec2(gx, gy)) * 0.25;

    float edgeAA = max(fwidth(strength) * 1.5, 0.008);
    return smoothstep(0.0132 - edgeAA, 0.1485 + edgeAA, strength);
}

float oldBlueprintLine(vec2 uv) {
    return blueprintLine(uv, true);
}

float newBlueprintLine(vec2 uv) {
    return blueprintLine(uv, false);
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

    vec3 result;

    // Phase 1: develop the current wallpaper into its blueprint.
    if (p < 0.30) {
        float phase = smootherstep01(p / 0.30);
        float lines = oldBlueprintLine(uv);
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

        float oldLines = oldBlueprintLine(oldUv);
        float newLines = newBlueprintLine(newUv);
        float morphLines = mix(oldLines, newLines, phase);

        result = blueprintColor(morphLines);
    }
    // Phase 3: resolve the transported new blueprint into the full-color image.
    else {
        float phase = smootherstep01((p - 0.70) / 0.30);
        float lines = newBlueprintLine(uv);
        vec3 newBlueprint = blueprintColor(lines);
        result = mix(newBlueprint, newColor.rgb, phase);
    }

    float alpha = mix(oldColor.a, newColor.a, p);
    fragColor = vec4(result, alpha) * qt_Opacity;
}
