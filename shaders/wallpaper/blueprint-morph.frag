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

float oldLuminance(vec2 uv) {
    return dot(oldImage(uv).rgb, vec3(0.2126, 0.7152, 0.0722));
}

float newLuminance(vec2 uv) {
    return dot(newImage(uv).rgb, vec3(0.2126, 0.7152, 0.0722));
}

float morphLuminance(vec2 uv, float morph) {
    return mix(oldLuminance(uv), newLuminance(uv), morph);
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

// Blend the underlying image luminance first, then extract its lines. This
// morphs the drawing itself instead of cross-fading two finished blueprints.
float morphedBlueprintLine(vec2 uv, vec2 texel, float morph) {
    float center = morphLuminance(uv, morph);
    return blueprintLine(
        center,
        morphLuminance(uv - vec2(texel.x, 0.0), morph),
        morphLuminance(uv + vec2(texel.x, 0.0), morph),
        morphLuminance(uv - vec2(0.0, texel.y), morph),
        morphLuminance(uv + vec2(0.0, texel.y), morph)
    );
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
    // Phase 2: morph the old line drawing into the next wallpaper's blueprint.
    else if (p < 0.70) {
        float phase = smootherstep01((p - 0.30) / 0.40);
        float lines = morphedBlueprintLine(uv, texel, phase);
        result = blueprintColor(lines);
    }
    // Phase 3: resolve the new blueprint back into the full-color wallpaper.
    else {
        float phase = smootherstep01((p - 0.70) / 0.30);
        float lines = newBlueprintLine(uv, texel);
        vec3 newBlueprint = blueprintColor(lines);
        result = mix(newBlueprint, newColor.rgb, phase);
    }

    float alpha = mix(oldColor.a, newColor.a, p);
    fragColor = vec4(result, alpha) * qt_Opacity;
}
