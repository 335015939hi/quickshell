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

    float p = smootherstep01(rawProgress);
    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 point = uv * vec2(aspect, 1.0);
    float frostField = fbm(point * 7.0 + vec2(p * 0.32, -p * 0.21));

    float edgeDistance = min(min(uv.x, 1.0 - uv.x),
        min(uv.y, 1.0 - uv.y));

    // Grow frost from every edge before melting it away to reveal the new image.
    float growth = 0.56 * smootherstep01(p / 0.52);
    float jaggedFront = growth + (frostField - 0.5) * 0.07;
    float coverage = 1.0 - smoothstep(
        jaggedFront - 0.055, jaggedFront + 0.055, edgeDistance
    );
    coverage *= smootherstep01(p / 0.12);

    float melt = smootherstep01((p - 0.42) / 0.58);
    float reveal = melt;
    float iceAmount = coverage * (1.0 - melt);

    vec2 texel = 1.0 / max(resolution, vec2(1.0));
    float h = fbm(point * 22.0);
    float hx = fbm((point + vec2(texel.x * aspect, 0.0)) * 22.0);
    float hy = fbm((point + vec2(0.0, texel.y)) * 22.0);
    vec2 normal = vec2(hx - h, hy - h);
    vec2 refractedUv = clamp(
        uv + normal * iceAmount * 0.018,
        vec2(0.001), vec2(0.999)
    );

    vec4 refractedOld = texture(fromSource, refractedUv);
    vec4 refractedNew = texture(toSource, refractedUv);
    vec4 base = mix(refractedOld, refractedNew, reveal);

    float crystalField = fbm(point * 25.0 + vec2(p * 0.18, 4.7));
    float ridges = 1.0 - smoothstep(0.012, 0.065,
        abs(crystalField - 0.5));
    float crystals = smoothstep(0.57, 0.78, crystalField);
    vec3 iceTint = mix(vec3(0.76, 0.90, 0.99), matugenPrimary.rgb, 0.18);
    vec3 iceColor = mix(base.rgb, iceTint, 0.20 + crystals * 0.27);
    iceColor += matugenOnSurface.rgb * ridges * 0.18;

    float iceEdge = exp(-abs(edgeDistance - jaggedFront) * 72.0)
        * coverage * (1.0 - melt);
    iceColor += matugenTertiary.rgb * iceEdge * 0.20;

    vec3 color = mix(base.rgb, iceColor, iceAmount * 0.92);
    fragColor = vec4(color, mix(oldColor.a, newColor.a, reveal)) * qt_Opacity;
}
