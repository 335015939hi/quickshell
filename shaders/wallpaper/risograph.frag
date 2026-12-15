#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float randomSeed;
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

float halftoneDot(float inkAmount, vec2 uv, float angle) {
    vec2 point = uv * resolution / 7.0;
    float c = cos(angle);
    float s = sin(angle);
    point = mat2(c, -s, s, c) * point;

    vec2 cell = fract(point) - 0.5;
    float radius = 0.025 + 0.47 * sqrt(clamp(inkAmount, 0.0, 1.0));
    float antialias = 1.15 / 7.0;

    return 1.0 - smoothstep(
        radius - antialias,
        radius + antialias,
        length(cell)
    );
}

vec4 cmykAt(vec2 uv) {
    vec3 rgb = toAt(uv).rgb;
    float k = min(1.0 - rgb.r, min(1.0 - rgb.g, 1.0 - rgb.b));
    float inverseK = 1.0 / max(1.0 - k, 0.001);

    float c = (1.0 - rgb.r - k) * inverseK;
    float m = (1.0 - rgb.g - k) * inverseK;
    float y = (1.0 - rgb.b - k) * inverseK;

    return vec4(
        clamp(c, 0.0, 1.0),
        clamp(m, 0.0, 1.0),
        clamp(y, 0.0, 1.0),
        clamp(k, 0.0, 1.0)
    );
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

    // Each plate has its own registration offset and enters in sequence.
    float cyanPass = smootherstep01((p - 0.00) / 0.30);
    float magentaPass = smootherstep01((p - 0.17) / 0.30);
    float yellowPass = smootherstep01((p - 0.34) / 0.30);
    float blackPass = smootherstep01((p - 0.51) / 0.30);

    vec2 seedOffset = vec2(randomSeed * 113.1, randomSeed * 71.7);
    vec2 cyanJitter = vec2(hash21(seedOffset + vec2(1.2, 3.4)),
        hash21(seedOffset + vec2(5.6, 7.8))) - 0.5;
    vec2 magentaJitter = vec2(hash21(seedOffset + vec2(9.1, 2.3)),
        hash21(seedOffset + vec2(4.7, 8.2))) - 0.5;
    vec2 yellowJitter = vec2(hash21(seedOffset + vec2(6.3, 1.9)),
        hash21(seedOffset + vec2(3.8, 5.4))) - 0.5;
    vec2 cyanOffset = (vec2(-1.1, 0.45) + cyanJitter * 2.2)
        / max(resolution, vec2(1.0)) * (1.0 - cyanPass);
    vec2 magentaOffset = (vec2(0.75, -0.85) + magentaJitter * 2.2)
        / max(resolution, vec2(1.0)) * (1.0 - magentaPass);
    vec2 yellowOffset = (vec2(0.45, 0.9) + yellowJitter * 2.2)
        / max(resolution, vec2(1.0)) * (1.0 - yellowPass);

    vec4 cyanInk = cmykAt(uv + cyanOffset);
    vec4 magentaInk = cmykAt(uv + magentaOffset);
    vec4 yellowInk = cmykAt(uv + yellowOffset);
    vec4 blackInk = cmykAt(uv);

    float cyanDots = halftoneDot(cyanInk.r, uv + cyanOffset, 15.0 * PI / 180.0);
    float magentaDots = halftoneDot(magentaInk.g, uv + magentaOffset, 75.0 * PI / 180.0);
    float yellowDots = halftoneDot(yellowInk.b, uv + yellowOffset, 0.0);
    float blackDots = halftoneDot(blackInk.a, uv, 45.0 * PI / 180.0);

    vec3 paper = vec3(0.955, 0.935, 0.865);
    float paperGrain = noise21(uv * resolution * 0.19 + seedOffset * 13.0) - 0.5;
    paper += paperGrain * 0.018;

    vec3 printed = paper;
    printed *= mix(vec3(1.0), vec3(0.035, 0.66, 0.70), cyanDots * cyanPass);
    printed *= mix(vec3(1.0), vec3(0.83, 0.055, 0.39), magentaDots * magentaPass);
    printed *= mix(vec3(1.0), vec3(0.98, 0.79, 0.055), yellowDots * yellowPass);
    printed *= mix(vec3(1.0), vec3(0.075, 0.075, 0.085), blackDots * blackPass);

    float inkTexture = (cyanDots + magentaDots + yellowDots + blackDots) * 0.25;
    printed += matugenOnSurface.rgb * inkTexture * 0.012;

    vec3 oldColor = fromAt(uv).rgb;
    float paperTakeover = smootherstep01(p / 0.20);
    vec3 result = mix(oldColor, printed, paperTakeover);

    // Resolve the deliberately misregistered print into the clean source image.
    float registrationLock = smootherstep01((p - 0.78) / 0.21);
    result = mix(result, toAt(uv).rgb, registrationLock);

    fragColor = vec4(result, mix(fromAt(uv).a, toAt(uv).a, p)) * qt_Opacity;
}
