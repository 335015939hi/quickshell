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

    // Preserve exact endpoints without sampling the unused texture. Once
    // the flip is complete, the old wallpaper texture can be released.
    if (p <= 0.0) {
        fragColor = texture(fromSource, uv) * qt_Opacity;
        return;
    }
    if (p >= 1.0) {
        fragColor = texture(toSource, uv) * qt_Opacity;
        return;
    }

    vec4 oldColor = texture(fromSource, uv);
    vec4 newColor = texture(toSource, uv);

    const vec2 grid = vec2(24.0, 14.0);
    vec2 gridPosition = uv * grid;
    vec2 cell = min(floor(gridPosition), grid - vec2(1.0));
    vec2 screenLocal = gridPosition - cell - vec2(0.5);

    float seed = hash21(cell);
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
    float direction = seed < 0.5 ? -1.0 : 1.0;
    float angle = direction * PI * tileProgress;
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
        smoothstep(edgeMin - edgeAA, edgeMin + edgeAA, screenLocal.x)
        * (1.0 - smoothstep(edgeMax - edgeAA, edgeMax + edgeAA, screenLocal.x));
    // Suppress sub-pixel gaps during the first few degrees of rotation.
    // They otherwise appear as a stationary grid before the cards visibly move.
    float coverageFade = smoothstep(0.14, 0.34, rotationAmount);
    float cardCoverage = mix(1.0, projectedCoverage, coverageFade);

    float tileX = clamp(
        unprojectTileX(screenLocal.x, cosine, sine),
        -0.5, 0.5
    );
    vec2 tileUv = vec2(tileX + 0.5, screenLocal.y + 0.5);

    vec4 tileColor;
    if (cosine >= 0.0) {
        // Front face: the outgoing wallpaper.
        vec2 sourceUv = (cell + tileUv) / grid;
        tileColor = texture(fromSource, clamp(sourceUv, vec2(0.001), vec2(0.999)));
    } else {
        // Back face: flip its horizontal texture coordinate so the new
        // wallpaper reads correctly once the card has completed its turn.
        vec2 backUv = vec2(1.0 - tileUv.x, tileUv.y);
        vec2 sourceUv = (cell + backUv) / grid;
        tileColor = texture(toSource, clamp(sourceUv, vec2(0.001), vec2(0.999)));
    }

    // Texture remapping must follow the delayed rotation, not the undelayed
    // local clock. Otherwise a tile can draw seams before its own turn starts.
    // Match activation to the same small-angle window that opens the gaps.
    float tileActivation = smoothstep(0.04, 0.12, tileProgress);
    tileColor = mix(oldColor, tileColor, tileActivation);

    // Simple directional lighting makes the cards read as physical surfaces.
    // Keep the face normal continuous as the card passes edge-on and turns
    // around; only the horizontal component changes with the rotation.
    vec3 normal = normalize(vec3(sine, 0.0, abs(cosine)));
    vec3 lightDirection = normalize(vec3(-0.38, 0.48, 0.80));
    float diffuse = max(dot(normal, lightDirection), 0.0);
    float shadingAmount = rotationAmount * tileActivation;
    float lighting = mix(1.0, 0.76 + 0.24 * diffuse, shadingAmount);

    // Slightly darken the card edges and show a narrow edge highlight while
    // the tiles are close to edge-on.
    float tileEdge = max(
        smoothstep(0.40, 0.50, abs(tileX)),
        smoothstep(0.43, 0.50, abs(screenLocal.y))
    );
    tileColor.rgb *= 1.0 - tileEdge * shadingAmount * 0.12;

    float edgeOn = pow(1.0 - abs(cosine), 10.0);
    tileColor.rgb = mix(
        tileColor.rgb,
        matugenOnSurface.rgb,
        edgeOn * shadingAmount * 0.16
    );
    tileColor.rgb *= lighting;

    // The destination wallpaper is the layer behind the rotating cards.
    vec3 color = mix(newColor.rgb, tileColor.rgb, cardCoverage);

    // A soft moving shadow gives the gaps a little depth without leaving
    // dark seams once the cards have settled.
    float distanceToEdge = min(
        abs(screenLocal.x - edgeMin),
        abs(screenLocal.x - edgeMax)
    );
    float edgeShadow = exp(-distanceToEdge * 55.0)
        * (1.0 - cardCoverage)
        * rotationAmount
        * 0.18;
    color *= 1.0 - edgeShadow;

    fragColor = vec4(color, mix(newColor.a, tileColor.a, cardCoverage))
        * qt_Opacity;
}
