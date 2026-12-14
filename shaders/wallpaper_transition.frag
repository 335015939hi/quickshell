#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    int effectType;
    vec2 resolution;
};

layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise21(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0)), f.x), f.y);
}

vec2 rotate2d(vec2 p, float a) {
    float c = cos(a);
    float s = sin(a);
    return mat2(c, -s, s, c) * p;
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 centered = (uv - 0.5) * vec2(aspect, 1.0);
    float p = clamp(progress, 0.0, 1.0);
    float radiusMax = 0.5 * length(vec2(aspect, 1.0));

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);
    float mask = p;

    if (effectType == 0) {
        float d = length(centered);
        float r = p * (radiusMax + 0.04);
        mask = 1.0 - smoothstep(r - 0.025, r + 0.025, d);
    } else if (effectType == 1) {
        float n = noise21(uv * resolution / 34.0);
        mask = smoothstep(n - 0.045, n + 0.045, p);
    } else if (effectType == 2) {
        float band = floor(uv.x * 18.0);
        mask = smoothstep(0.0, 0.12, p * 1.18 - fract(band * 0.618));
    } else if (effectType == 3) {
        float d = length(centered);
        float wave = sin(d * 72.0 - p * 85.0) * 0.012 * (1.0 - p);
        vec2 warped = uv + normalize(centered + vec2(0.00001)) * wave / vec2(aspect, 1.0);
        newColor = texture(toSource, clamp(warped, 0.0, 1.0));
        float r = p * (radiusMax + 0.04);
        mask = 1.0 - smoothstep(r - 0.035, r + 0.035, d);
    } else if (effectType == 4) {
        vec2 grid = max(vec2(1.0), resolution / mix(28.0, 2.0, p));
        vec2 pixelUv = (floor(uv * grid) + 0.5) / grid;
        newColor = texture(toSource, clamp(pixelUv, 0.0, 1.0));
        float n = hash21(floor(uv * resolution / 24.0));
        mask = smoothstep(n - 0.04, n + 0.04, p);
    } else if (effectType == 5) {
        float d = uv.x + uv.y;
        mask = 1.0 - smoothstep(p * 2.1 - 0.025, p * 2.1 + 0.025, d);
    } else if (effectType == 6) {
        float d = length(centered) / max(radiusMax, 0.0001);
        vec2 warped = rotate2d(uv - 0.5, (1.0 - p) * 5.0 * (1.0 - d)) + 0.5;
        newColor = texture(toSource, clamp(warped, 0.0, 1.0));
        mask = p;
    } else if (effectType == 7) {
        vec2 cell = floor(uv * vec2(18.0, 10.0));
        mask = smoothstep(0.0, 0.12, p * 2.0 - mod(cell.x + cell.y, 2.0));
    } else if (effectType == 8) {
        float d = abs(centered.x) + abs(centered.y);
        float r = p * (aspect * 0.5 + 0.5);
        mask = 1.0 - smoothstep(r - 0.025, r + 0.025, d);
    } else if (effectType == 9) {
        float angle = atan(centered.y, centered.x);
        float rays = 0.5 + 0.5 * cos(angle * 12.0);
        float d = length(centered) - rays * 0.10;
        float r = p * (radiusMax + 0.1);
        mask = 1.0 - smoothstep(r - 0.025, r + 0.025, d);
    } else if (effectType == 10) {
        float band = floor(uv.y * 12.0);
        mask = smoothstep(0.0, 0.12, p * 1.2 - fract(band * 0.754));
    } else if (effectType == 11) {
        float luma = dot(newColor.rgb, vec3(0.2126, 0.7152, 0.0722));
        mask = smoothstep(luma - 0.12, luma + 0.12, p);
    } else if (effectType == 12) {
        float d = abs(uv.x - 0.5) * 2.0;
        mask = 1.0 - smoothstep(p - 0.02, p + 0.02, d);
    } else if (effectType == 13) {
        float d = abs(uv.y - 0.5) * 2.0;
        mask = 1.0 - smoothstep(p - 0.02, p + 0.02, d);
    } else if (effectType == 14) {
        float angle = atan(centered.y, centered.x);
        float d = length(centered) / max(radiusMax, 0.0001);
        float spiral = d + angle / 6.2831853 * 0.55;
        mask = 1.0 - smoothstep(p - 0.025, p + 0.025, spiral);
    } else if (effectType == 15) {
        vec2 cell = floor(uv * vec2(24.0, 14.0));
        float n = hash21(cell);
        mask = smoothstep(0.0, 0.08, p * 1.25 - n * 0.25);
    }

    // Keep the endpoints exact: several soft masks otherwise leak
    // a small amount of the incoming image at progress 0 or remain partial at 1.
    if (p <= 0.0)
        mask = 0.0;
    else if (p >= 1.0)
        mask = 1.0;

    fragColor = mix(oldColor, newColor, clamp(mask, 0.0, 1.0)) * qt_Opacity;
}
