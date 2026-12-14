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

vec2 rotate2d(vec2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat2(c, -s, s, c) * p;
}
float hashCell(vec2 cell, float seed) {
    return hash21(cell + vec2(seed, seed * 1.73));
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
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

    float aspect = resolution.x / max(resolution.y, 1.0);
    vec2 grid = max(floor(resolution / 72.0), vec2(8.0));
    vec2 cell = floor(uv * grid);
    vec2 center = (cell + 0.5) / grid;
    vec2 local = (uv - center) * grid;

    float random = hashCell(cell, 3.7);
    vec2 randomDirection = vec2(hashCell(cell, 11.2), hashCell(cell, 29.4)) - 0.5;
    vec2 radial = (center - 0.5) * vec2(aspect, 1.0);
    vec2 direction = normalize(radial + randomDirection * 0.7 + vec2(0.0001, 0.0));
    vec2 velocity = vec2(direction.x / max(aspect, 0.001), direction.y);

    float delay = random * 0.22;
    float t = clamp((p - delay) / 0.78, 0.0, 1.0);
    float spin = (hashCell(cell, 17.7) - 0.5) * 3.8;
    float angle = spin * t;
    float scale = mix(1.0, 0.12, t);
    vec2 travel = velocity * (0.18 + random * 0.10) * t * t;
    vec2 sourceLocal = rotate2d(local - travel * grid, -angle) / scale;
    vec2 sourceUv = center + sourceLocal / grid;

    float extent = max(abs(sourceLocal.x), abs(sourceLocal.y));
    float inside = 1.0 - smoothstep(0.47, 0.51, extent);
    float shardAlpha = inside * (1.0 - smoothstep(0.56, 1.0, t));

    vec4 shard = texture(fromSource, clamp(sourceUv, vec2(0.001), vec2(0.999)));
    float edge = 1.0 - smoothstep(0.40, 0.49, extent);
    float edgeLight = edge * sin(3.14159265 * t) * (1.0 - t);
    shard.rgb = mix(shard.rgb, matugenTertiary.rgb, edgeLight * 0.52);

    fragColor = mix(newColor, shard, shardAlpha) * qt_Opacity;
}
