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

// Each channel transitions uniformly across the entire image. The random
// seed is supplied once per wallpaper change by Wallpaper.qml's Math.random().
float channelProgress(float p, int stage) {
    // Start channels 12% of the transition apart, but let each channel
    // crossfade over 76% of the total duration. The fades therefore overlap
    // instead of one channel finishing before the next begins.
    const float stagger = 0.21666667;
    const float duration = 0.56666667;
    float start = float(stage) * stagger;
    float localProgress = clamp((p - start) / duration, 0.0, 1.0);
    return smoothstep(0.0, 1.0, localProgress);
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

    // Choose one of the six channel permutations once per transition.
    // This uses the per-transition random seed directly, never pixel coordinates.
    int channelOrder = min(int(floor(clamp(randomSeed, 0.0, 0.999999) * 6.0)), 5);

    vec3 channelMix;
    if (channelOrder == 0) {          // R, G, B
        channelMix.r = channelProgress(p, 0);
        channelMix.g = channelProgress(p, 1);
        channelMix.b = channelProgress(p, 2);
    } else if (channelOrder == 1) {   // R, B, G
        channelMix.r = channelProgress(p, 0);
        channelMix.b = channelProgress(p, 1);
        channelMix.g = channelProgress(p, 2);
    } else if (channelOrder == 2) {   // G, R, B
        channelMix.g = channelProgress(p, 0);
        channelMix.r = channelProgress(p, 1);
        channelMix.b = channelProgress(p, 2);
    } else if (channelOrder == 3) {   // G, B, R
        channelMix.g = channelProgress(p, 0);
        channelMix.b = channelProgress(p, 1);
        channelMix.r = channelProgress(p, 2);
    } else if (channelOrder == 4) {   // B, R, G
        channelMix.b = channelProgress(p, 0);
        channelMix.r = channelProgress(p, 1);
        channelMix.g = channelProgress(p, 2);
    } else {                          // B, G, R
        channelMix.b = channelProgress(p, 0);
        channelMix.g = channelProgress(p, 1);
        channelMix.r = channelProgress(p, 2);
    }

    // Every pixel receives exactly the same per-channel mix factors:
    // no spatial mask, noise, or spreading. Each channel crossfades globally.
    vec3 rgb = mix(oldColor.rgb, newColor.rgb, channelMix);
    float alpha = mix(oldColor.a, newColor.a, p);
    fragColor = vec4(rgb, alpha) * qt_Opacity;
}
