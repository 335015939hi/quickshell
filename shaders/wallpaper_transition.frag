#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    int effectType;
    vec2 resolution;
    vec4 matugenPrimary;
    vec4 matugenSecondary;
    vec4 matugenTertiary;
    vec4 matugenSurface;
    vec4 matugenOnSurface;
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
        // Random tile reveal
        vec2 cell = floor(uv * vec2(24.0, 14.0));
        float n = hash21(cell);
        mask = smoothstep(0.0, 0.08, p * 1.25 - n * 0.25);
    } else if (effectType == 15) {
        // Matugen ribbon: a diagonal sweep with a palette-colored leading edge.
        float front = uv.x + (uv.y - 0.5) * 0.22 - p * 1.22;
        mask = 1.0 - smoothstep(-0.025, 0.025, front);
        float edge = 1.0 - smoothstep(0.008, 0.075, abs(front));
        vec3 tint = mix(matugenPrimary.rgb, matugenTertiary.rgb, uv.y);
        newColor.rgb = mix(newColor.rgb, tint, edge * 0.72);
    } else if (effectType == 16) {
        // Aurora curtain: a gently undulating reveal with a green/blue palette glow.
        float front = 1.0 - p
            + sin(uv.x * 10.0 + p * 5.0) * 0.085 * (0.35 + 0.65 * (1.0 - p));
        float distanceToFront = uv.y - front;
        mask = 1.0 - smoothstep(-0.025, 0.025, distanceToFront);
        float glow = exp(-abs(distanceToFront) * 38.0) * 0.78;
        vec3 aurora = mix(matugenPrimary.rgb, matugenTertiary.rgb,
                          0.5 + 0.5 * sin(uv.x * 8.0 + p * 4.0));
        newColor.rgb = mix(newColor.rgb, aurora, glow);
    } else if (effectType == 17) {
        // Hex mosaic: staggered hexagonal tiles with alternating Matugen accents.
        vec2 grid = uv * vec2(26.0, 15.0);
        vec2 cell = floor(grid);
        vec2 local = fract(grid) - 0.5;
        local.x *= 1.1547;
        float hexDistance = max(abs(local.y),
                                abs(local.x) * 0.866025 + abs(local.y) * 0.5);
        float delay = hash21(cell) * 0.22;
        mask = smoothstep(delay, delay + 0.12, p * 1.22);
        float border = 1.0 - smoothstep(0.018, 0.055, abs(hexDistance - 0.34));
        vec3 tileTint = mix(matugenSecondary.rgb, matugenTertiary.rgb,
                            hash21(cell + vec2(3.7, 8.2)));
        newColor.rgb = mix(newColor.rgb, tileTint,
                           border * mask * (1.0 - p) * 0.72);
    } else if (effectType == 18) {
        // Ink bloom: a low-frequency fluid noise field with a soft colored edge.
        vec2 noiseUv = uv * resolution / 115.0;
        float ink = noise21(noiseUv + vec2(p * 0.72, -p * 0.38));
        float threshold = p * 1.12 - 0.06;
        mask = smoothstep(ink - 0.075, ink + 0.075, threshold);
        float edge = 1.0 - smoothstep(0.015, 0.12, abs(ink - threshold));
        vec3 inkTint = mix(matugenPrimary.rgb, matugenSecondary.rgb,
                           0.5 + 0.5 * sin(uv.y * 5.0 + p * 3.0));
        newColor.rgb = mix(newColor.rgb, inkTint, edge * 0.68);
    } else if (effectType == 19) {
        // Radial flare: an expanding ring of palette-colored light.
        float distanceFromCenter = length(centered);
        float front = p * (radiusMax + 0.08);
        float distanceToFront = distanceFromCenter - front;
        mask = 1.0 - smoothstep(-0.025, 0.025, distanceToFront);
        float flare = exp(-abs(distanceToFront) * 48.0);
        float angle = atan(centered.y, centered.x);
        vec3 flareTint = mix(matugenPrimary.rgb, matugenTertiary.rgb,
                             0.5 + 0.5 * sin(angle * 3.0));
        newColor.rgb = mix(newColor.rgb, flareTint, flare * 0.82);
    } else if (effectType == 20) {
        // Tile cascade: rectangular tiles cascade from a varied sequence.
        vec2 grid = uv * vec2(18.0, 10.0);
        vec2 cell = floor(grid);
        vec2 local = fract(grid);
        float delay = hash21(cell + vec2(5.1, 2.7)) * 0.32;
        float tileProgress = p * 1.32 - delay;
        mask = smoothstep(0.0, 0.11, tileProgress);
        float seam = min(min(local.x, 1.0 - local.x),
                         min(local.y, 1.0 - local.y));
        float edge = 1.0 - smoothstep(0.012, 0.045, seam);
        newColor.rgb = mix(newColor.rgb, matugenPrimary.rgb,
                           edge * mask * (1.0 - p) * 0.58);
    } else if (effectType == 21) {
        // Liquid wave: a warped vertical front with a secondary-color crest.
        float wave = sin(uv.y * 9.0 + p * 5.0) * 0.075
                   + sin(uv.y * 21.0 - p * 7.0) * 0.018;
        float front = uv.x - p * 1.15 + wave * (1.0 - p * 0.25);
        vec2 warpedUv = uv + vec2(sin(uv.y * 34.0 + p * 8.0) * 0.012
                                  * (1.0 - p), 0.0);
        newColor = texture(toSource, clamp(warpedUv, 0.0, 1.0));
        mask = 1.0 - smoothstep(-0.025, 0.025, front);
        float edge = exp(-abs(front) * 42.0) * 0.8;
        newColor.rgb = mix(newColor.rgb, matugenSecondary.rgb, edge);
    } else if (effectType == 22) {
        // Scanline sweep: a bottom-to-top reveal with a bright accent line.
        float front = 1.0 - p - uv.y;
        mask = 1.0 - smoothstep(-0.018, 0.018, front);
        float edge = exp(-abs(front) * 65.0);
        float scanline = 0.5 + 0.5 * sin(uv.y * resolution.y * 0.42);
        vec3 scanTint = mix(matugenPrimary.rgb, matugenOnSurface.rgb, scanline);
        newColor.rgb = mix(newColor.rgb, scanTint, edge * 0.82);
        newColor.rgb = mix(newColor.rgb, matugenSurface.rgb,
                           edge * (1.0 - scanline) * 0.16);
    } else if (effectType == 23) {
        // Prism sweep: a diagonal front with a three-color Matugen fringe.
        float front = uv.x + uv.y * 0.72 - p * 1.75;
        mask = 1.0 - smoothstep(-0.028, 0.028, front);
        float edge = 1.0 - smoothstep(0.008, 0.095, abs(front));
        float phase = fract(uv.y * 0.72 + p * 0.25);
        vec3 prism = phase < 0.5
            ? mix(matugenPrimary.rgb, matugenSecondary.rgb, phase * 2.0)
            : mix(matugenSecondary.rgb, matugenTertiary.rgb, (phase - 0.5) * 2.0);
        newColor.rgb = mix(newColor.rgb, prism, edge * 0.76);
    } else if (effectType == 24) {
        // Starfield: a descending reveal accompanied by small palette-colored stars.
        float front = 1.0 - p * 1.18 - uv.y;
        mask = 1.0 - smoothstep(-0.03, 0.03, front);
        vec2 starGrid = uv * vec2(42.0, 24.0);
        vec2 starCell = floor(starGrid);
        vec2 starPosition = fract(starGrid)
            - vec2(hash21(starCell + vec2(1.7, 3.1)),
                   hash21(starCell + vec2(7.2, 4.6)));
        float starDistance = length(starPosition);
        float star = 1.0 - smoothstep(0.035, 0.11, starDistance);
        float sparkle = star * (1.0 - smoothstep(0.0, 0.20, abs(front)));
        vec3 starTint = mix(matugenTertiary.rgb, matugenOnSurface.rgb,
                            hash21(starCell + vec2(2.4, 9.1)));
        newColor.rgb = mix(newColor.rgb, starTint, sparkle * 0.95);
    }

    // Keep the endpoints exact: several soft masks otherwise leak
    // a small amount of the incoming image at progress 0 or remain partial at 1.
    if (p <= 0.0)
        mask = 0.0;
    else if (p >= 1.0)
        mask = 1.0;

    fragColor = mix(oldColor, newColor, clamp(mask, 0.0, 1.0)) * qt_Opacity;
}
