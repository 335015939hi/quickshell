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
    float randomSeed;
};

layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;

const float PI = 3.14159265359;
const float CAMERA_DISTANCE = 2.4;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + vec2(45.32));
    return fract(p.x * p.y);
}

float smootherstep01(float x) {
    x = clamp(x, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

// Reproduce Image.PreserveAspectCrop for direct Image texture samplers.
// Image samplers expose the original texture and do not apply the QML fillMode.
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

// Perspective projection of a point on a tile rotating around its vertical axis.
// x is expressed in tile-width units, with the tile spanning -0.5 to 0.5.
float projectTileX(float x, float cosine, float sine) {
    return CAMERA_DISTANCE * x * cosine
        / (CAMERA_DISTANCE + x * sine);
}

// Inverse perspective projection: recover the tile-space coordinate for
// this screen-space fragment.
float unprojectTileX(float screenX, float cosine, float sine) {
    float denominator = CAMERA_DISTANCE * cosine - screenX * sine;
    if (abs(denominator) < 0.0001)
        return 0.0;
    return screenX * CAMERA_DISTANCE / denominator;
}

void main() {
    vec2 uv = clamp(qt_TexCoord0, vec2(0.0), vec2(1.0));
    float p = clamp(progress, 0.0, 1.0);

    // Direct Image samplers avoid the extra ShaderEffectSource framebuffer.
    // Crop their raw textures to match Image.PreserveAspectCrop.
    vec2 fromUv = cropUv(uv, fromImageSize);
    vec2 toUv = cropUv(uv, toImageSize);

    // Preserve exact endpoints without sampling the unused texture.
    if (p <= 0.0) {
        fragColor = texture(fromSource, fromUv) * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = texture(toSource, toUv) * qt_Opacity;
        return;
    }

    vec4 oldColor = texture(fromSource, fromUv);
    vec4 newColor = texture(toSource, toUv);

    const vec2 grid = vec2(24.0, 14.0);
    vec2 gridPosition = uv * grid;
    vec2 cell = min(floor(gridPosition), grid - vec2(1.0));
    vec2 screenLocal = gridPosition - cell - vec2(0.5);

    vec2 seedOffset = vec2(randomSeed * 53.7, randomSeed * 91.7);
    float seed = hash21(cell + seedOffset + vec2(17.3, 41.9));
    float orientation = floor(hash21(cell + seedOffset + vec2(67.3, 18.9)) * 4.0);
    bool verticalFlip = orientation >= 2.0;
    float axisSign = mod(orientation, 2.0) < 0.5 ? 1.0 : -1.0;
    float screenAxis = (verticalFlip ? screenLocal.y : screenLocal.x) * axisSign;
    float transverse = verticalFlip ? screenLocal.x : screenLocal.y;
    // Start tiles across a compact window. A short flat threshold keeps
    // sub-pixel texture remapping from drawing hairline seams before a tile
    // has moved enough to read as an actual flip.
    float delay = seed * 0.20;
    float localProgress = clamp(
        (p - delay) / max(1.0 - delay, 0.001),
        0.0, 1.0
    );
    const float startThreshold = 0.04;
    float tileProgress = smootherstep01(
        (localProgress - startThreshold) / (1.0 - startThreshold)
    );
    // Tiles rotate in both directions and finish at a half-turn, exposing
    // their new-wallpaper backside.
    float angle = PI * tileProgress;
    float cosine = cos(angle);
    float sine = sin(angle);
    // Use the actual projected rotation to drive coverage and lighting.
    float rotationAmount = abs(sine);

    // Find the projected left and right edges of this rotating tile.
    float projectedLeft = projectTileX(-0.5, cosine, sine);
    float projectedRight = projectTileX(0.5, cosine, sine);
    float edgeMin = min(projectedLeft, projectedRight);
    float edgeMax = max(projectedLeft, projectedRight);

    // Antialias the projected edges, but do not expose the destination
    // between tiles while they are still flat. Fade the geometric coverage
    // in with the rotation so stationary/delayed tiles remain seamless.
    const float edgeAA = 0.012;
    float projectedCoverage =
        smoothstep(edgeMin - edgeAA, edgeMin + edgeAA, screenAxis)
        * (1.0 - smoothstep(edgeMax - edgeAA, edgeMax + edgeAA, screenAxis));
    // Suppress sub-pixel gaps during the first few degrees of rotation.
    // They otherwise appear as a stationary grid before the cards visibly move.
    float coverageFade = smoothstep(0.14, 0.34, rotationAmount);
    float cardCoverage = mix(1.0, projectedCoverage, coverageFade);

    float tileX = clamp(
        unprojectTileX(screenAxis, cosine, sine),
        -0.5, 0.5
    );
    vec2 tileUv = verticalFlip
        ? vec2(transverse + 0.5, axisSign * tileX + 0.5)
        : vec2(axisSign * tileX + 0.5, transverse + 0.5);

    vec4 tileColor;
    if (cosine >= 0.0) {
        // Front face: the outgoing wallpaper.
        vec2 sourceUv = cropUv((cell + tileUv) / grid, fromImageSize);
        tileColor = texture(fromSource, sourceUv);
    } else {
        // Back face: flip its horizontal texture coordinate so the new
        // wallpaper reads correctly once the card has completed its turn.
        vec2 backUv = verticalFlip
            ? vec2(tileUv.x, 1.0 - tileUv.y)
            : vec2(1.0 - tileUv.x, tileUv.y);
        vec2 sourceUv = cropUv((cell + backUv) / grid, toImageSize);
        tileColor = texture(toSource, sourceUv);
    }

    // Texture remapping must follow the delayed rotation, not the undelayed
    // local clock. Otherwise a tile can draw seams before its own turn starts.
    // Match activation to the same small-angle window that opens the gaps.
    float tileActivation = smoothstep(0.04, 0.12, tileProgress);
    tileColor = mix(oldColor, tileColor, tileActivation);

    // Keep source colors unchanged. The perspective distortion, back-face
    // sampling and exposed destination gaps provide the 3D cue; per-face
    // lighting and edge shadows alter the wallpaper's overall exposure and
    // cause a visible dark-to-light pulse over the course of the transition.
    vec3 color = mix(newColor.rgb, tileColor.rgb, cardCoverage);

    fragColor = vec4(color, mix(newColor.a, tileColor.a, cardCoverage))
        * qt_Opacity;
}
