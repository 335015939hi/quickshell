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

    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 grid = vec2(13.0 * aspect / 1.7777778, 8.0);
    vec2 gridPosition = uv * grid;
    vec2 cell = floor(gridPosition);
    vec2 local = fract(gridPosition);

    // Alternate the diagonal direction so neighboring panels form a folded sheet.
    float diagonalType = mod(cell.x + cell.y, 2.0);
    float signedDistance;
    vec2 foldNormal;

    if (diagonalType < 1.0) {
        signedDistance = local.y - local.x;
        foldNormal = normalize(vec2(-1.0, 1.0));
    } else {
        signedDistance = local.x + local.y - 1.0;
        foldNormal = normalize(vec2(1.0, 1.0));
    }

    float triangle = step(0.0, signedDistance);
    float seed = hash21(cell + vec2(triangle * 31.7, diagonalType * 19.3));
    float delay = seed * 0.48;
    float localProgress = smootherstep01(
        (p - delay) / max(1.0 - delay, 0.001)
    );

    float direction = seed < 0.5 ? -1.0 : 1.0;
    float angle = direction * PI * localProgress;
    float hinge = sin(angle);

    vec2 displacement = foldNormal * sign(signedDistance)
        * hinge * 0.105 / grid;
    vec2 oldUv = clamp(uv + displacement, vec2(0.001), vec2(0.999));

    vec4 oldPanel = fromAt(oldUv);
    vec4 newPanel = toAt(uv);

    // The reverse side of each triangular flap progressively becomes the new image.
    float backside = smoothstep(0.46, 0.91, localProgress);
    vec4 panel = mix(oldPanel, newPanel, backside);

    float faceLight = 0.72 + 0.28 * abs(cos(angle));
    panel.rgb *= faceLight;

    float crease = exp(-abs(signedDistance) * 115.0)
        * sin(PI * localProgress);
    float foldShadow = exp(-abs(signedDistance - 0.055) * 34.0)
        * sin(PI * localProgress);

    panel.rgb += matugenOnSurface.rgb * crease * 0.30;
    panel.rgb *= 1.0 - foldShadow * 0.19;

    // Fine panel edges make the tessellation read as folded paper rather than a dissolve.
    float edgeDistance = min(
        min(local.x, 1.0 - local.x),
        min(local.y, 1.0 - local.y)
    );
    float panelEdge = 1.0 - smoothstep(0.012, 0.035, edgeDistance);
    panel.rgb = mix(panel.rgb, matugenSurface.rgb, panelEdge * 0.07 * sin(PI * p));

    fragColor = panel * qt_Opacity;
}
