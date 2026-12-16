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

// rgb-reveal-next: use the selected wallpaper to define the spatial reveal field.
const bool USE_OLD_IMAGE = false;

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
        p = p * 2.03 + 17.1;
        amplitude *= 0.5;
    }

    return value;
}

float luminance(vec3 color) {
    return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

// Run the same luma-reveal mask once per channel, over one third of the
// transition. Channels are assigned to stages using a per-transition
// permutation from the random seed supplied by Wallpaper.qml.
float channelReveal(float p, int stage, float score) {
    float stageProgress = clamp(p * 3.0 - float(stage), 0.0, 1.0);
    float threshold = mix(-0.14, 1.14, stageProgress);
    return smoothstep(score - 0.13, score + 0.13, threshold);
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

    // Old/next determines only which image supplies the luma ordering field.
    vec3 orderingColor = USE_OLD_IMAGE ? oldColor.rgb : newColor.rgb;

    // Preserve luma-reveal's FBM texture, seed offset, grain strength and edge.
    vec2 seedOffset = vec2(randomSeed * 83.1, randomSeed * 197.7);
    float grain = fbm(uv * resolution / 95.0 + seedOffset) - 0.5;
    float score = luminance(orderingColor) + grain * 0.24;

    // Pick one of the six RGB permutations from the per-transition PRNG seed.
    // This is intentionally not derived from uv or any coordinate hash.
    // Wallpaper.qml sets randomSeed with Math.random() for each transition.
    int channelOrder = min(int(floor(clamp(randomSeed, 0.0, 0.999999) * 6.0)), 5);

    vec3 reveal = vec3(0.0);
    if (channelOrder == 0) {          // R, G, B
        reveal.r = channelReveal(p, 0, score);
        reveal.g = channelReveal(p, 1, score);
        reveal.b = channelReveal(p, 2, score);
    } else if (channelOrder == 1) {   // R, B, G
        reveal.r = channelReveal(p, 0, score);
        reveal.b = channelReveal(p, 1, score);
        reveal.g = channelReveal(p, 2, score);
    } else if (channelOrder == 2) {   // G, R, B
        reveal.g = channelReveal(p, 0, score);
        reveal.r = channelReveal(p, 1, score);
        reveal.b = channelReveal(p, 2, score);
    } else if (channelOrder == 3) {   // G, B, R
        reveal.g = channelReveal(p, 0, score);
        reveal.b = channelReveal(p, 1, score);
        reveal.r = channelReveal(p, 2, score);
    } else if (channelOrder == 4) {   // B, R, G
        reveal.b = channelReveal(p, 0, score);
        reveal.r = channelReveal(p, 1, score);
        reveal.g = channelReveal(p, 2, score);
    } else {                          // B, G, R
        reveal.b = channelReveal(p, 0, score);
        reveal.g = channelReveal(p, 1, score);
        reveal.r = channelReveal(p, 2, score);
    }

    vec3 rgb = mix(oldColor.rgb, newColor.rgb, reveal);
    float alpha = mix(oldColor.a, newColor.a, p);
    fragColor = vec4(rgb, alpha) * qt_Opacity;
}
