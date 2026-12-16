import QtQuick
import qs
import qs.services

Rectangle {
    id: root

    clip: true

    // Public configuration
    property int fillMode: Image.PreserveAspectCrop
    property bool smooth: true
    property bool transitionsEnabled: true

    property int transitionDuration: WallpaperService.transitionDuration

    // Internal state
    property string outgoingSource: ""
    property string incomingSource: WallpaperService.currentWallpaper

    property int activeTransition: 0
    property bool waitingForImage: false
    readonly property bool shaderTransitionSelected: WallpaperService.isShaderTransition(activeTransition)

    color: "#000000"

    // Used by the wipe transition.
    // 0 = completely hidden
    // 1 = completely revealed
    property real revealProgress: 1.0

    // Stop any previous transition.
    function stopAnimations() {
        matugenColorAnimation.stop();
        fadeAnimation.stop();
        horizontalAnimation.stop();
        verticalAnimation.stop();
        zoomAnimation.stop();
        wipeAnimation.stop();
        slideTogetherRight.stop();
        slideTogetherDown.stop();
        slideTogetherUp.stop();
        slideTogetherLeft.stop();
        shaderAnimation.stop();
        shaderWarmupTimer.stop();
        shaderFrozen = false;
        shaderRunning = false;
    }

    // Reset both image layers.
    function resetLayers() {
        outgoingImage.x = 0;
        outgoingImage.y = 0;
        outgoingImage.scale = 1;
        outgoingImage.opacity = 1;

        incomingImage.x = 0;
        incomingImage.y = 0;
        incomingImage.scale = 1;

        // Never expose the incoming image directly for shader transitions.
        // Keep it hidden throughout image loading and shader preparation.
        incomingImage.opacity = shaderTransitionSelected ? 0 : 1;

        revealProgress = 1.0;
        shaderProgress = 0.0;
    }

    // Called whenever the service changes its wallpaper.
    function changeWallpaper() {
        // Preserve the colors currently visible in the shader before Matugen
        // starts generating the palette for the incoming wallpaper.
        const currentPalette = currentMatugenPalette();
        stopAnimations();
        matugenPaletteFrom = currentPalette;
        matugenPaletteTo = currentPalette;
        matugenColorProgress = 1.0;
        matugenColorTargetPending = false;

        waitingForImage = false;
        waitingForShader = false;

        activeTransition = WallpaperService.transitionType;
        shaderRandomSeed = Math.random();

        outgoingSource = WallpaperService.previousWallpaper;
        incomingSource = WallpaperService.currentWallpaper;

        resetLayers();

        // Instant update when animations are disabled.
        if (!transitionsEnabled || incomingSource === "") {
            finishTransition();
            return;
        }

        waitingForImage = true;

        // The image may already be in Qt's image cache.
        if (incomingImage.status === Image.Ready) {
            startTransition();
        } else if (incomingImage.status === Image.Error) {
            finishTransition();
        }
    }

    // Start the selected transition after the image is ready.
    function startTransition() {
        if (!waitingForImage)
            return;

        // Do not start until both direct Image samplers have valid textures.
        if (shaderTransitionSelected && outgoingSource !== "" &&
            outgoingImage.status !== Image.Ready) {
            if (outgoingImage.status === Image.Error) {
                waitingForImage = false;
                incomingImage.opacity = 0;
                fadeAnimation.start();
            }
            return;
        }

        waitingForImage = false;
        WallpaperService.logTransition(activeTransition);

        //switch (-1) {
        switch (activeTransition) {
        case 0:
            // Crossfade
            incomingImage.opacity = 0;
            fadeAnimation.start();
            break;
        case 1:
            // Slide horizontally
            incomingImage.x = root.width;
            horizontalAnimation.start();
            break;
        case 2:
            // Slide vertically
            incomingImage.y = root.height;
            verticalAnimation.start();
            break;
        case 3:
            // Zoom
            incomingImage.opacity = 0;
            incomingImage.scale = 1.18;
            zoomAnimation.start();
            break;
        case 4:
            // Wipe from left to right
            revealProgress = 0;
            wipeAnimation.start();
            break;
        case 5:
            slideTogetherRight.start();
            break;
        case 6:
            slideTogetherLeft.start();
            break;
        case 7:
            slideTogetherUp.start();
            break;
        case 8:
            slideTogetherDown.start();
            break;
        default:
            if (shaderTransitionSelected) {
                const shaderKey = WallpaperService.shaderKeyForTransition(activeTransition);
                if (ShaderService.ensureCompiled(shaderKey, WallpaperService.shaderSourceForTransition(activeTransition))) {
                    startShaderTransition();
                } else {
                    waitingForShader = true;
                }
            } else {
                finishTransition();
            }
            break;
        }
    }

    function startShaderTransition() {
        waitingForShader = false;
        shaderProgress = 0;
        shaderFrozen = false;

        // Direct Image samplers ignore the Image item's opacity, so hide the
        // source items without changing the pixels available to the shader.
        outgoingImage.opacity = 0;

        // Start any palette update that arrived while the image or shader was
        // loading. Otherwise the colors remain frozen at the outgoing palette
        // until Matugen's file watcher reports the incoming palette.
        shaderRunning = true;
        startMatugenColorTransition();

        // Activate the effect at its exact first-frame state before advancing
        // progress. The warm-up allows the ShaderEffect to bind both textures.
        shaderWarmupTimer.start();
    }

    function completeShaderTransition() {
        if (!shaderRunning)
            return;

        // Progress 1 samples only the destination Image. Keep the ShaderEffect
        // on screen rather than switching back to the ordinary Image renderer.
        shaderProgress = 1.0;
        shaderFrozen = true;
        outgoingImage.opacity = 0;
        outgoingSource = "";
    }

    // Remove the outgoing image after the animation and its visual handoff.
    function finishTransition() {
        matugenColorAnimation.stop();
        matugenColorTargetPending = false;
        syncMatugenPaletteImmediately();

        waitingForImage = false;
        waitingForShader = false;
        shaderWarmupTimer.stop();
        shaderFrozen = false;
        shaderRunning = false;

        outgoingSource = "";

        outgoingImage.x = 0;
        outgoingImage.y = 0;
        outgoingImage.scale = 1;
        outgoingImage.opacity = 0;

        incomingImage.x = 0;
        incomingImage.y = 0;
        incomingImage.scale = 1;
        incomingImage.opacity = 1;

        revealProgress = 1.0;
    }

    // Listen for changes from the singleton.
    Connections {
        target: WallpaperService

        function onTransitionIdChanged() {
            root.changeWallpaper();
        }
    }

    property bool waitingForShader: false
    property bool shaderRunning: false
    property bool shaderFrozen: false
    property real shaderProgress: 0
    property real shaderRandomSeed: 0.0

    // The ShaderEffect gets a stable palette snapshot instead of reading
    // Matugen's live properties directly. This lets the palette move smoothly
    // even when Matugen finishes after the wallpaper animation has started.
    property var matugenPaletteFrom: readMatugenPalette()
    property var matugenPaletteTo: readMatugenPalette()
    property real matugenColorProgress: 1.0
    property int matugenColorDuration: transitionDuration
    property bool matugenColorTargetPending: false

    function readMatugenPalette() {
        return {
            primary: Matugen.primary,
            secondary: Matugen.secondary,
            tertiary: Matugen.tertiary,
            surface: Matugen.surface_container,
            onSurface: Matugen.on_surface,
            primaryContainer: Matugen.primary_container,
            onPrimaryContainer: Matugen.on_primary_container
        };
    }

    function interpolateMatugenColor(fromColor, toColor, amount) {
        const t = Math.max(0.0, Math.min(1.0, amount));
        return Qt.rgba(
            fromColor.r + (toColor.r - fromColor.r) * t,
            fromColor.g + (toColor.g - fromColor.g) * t,
            fromColor.b + (toColor.b - fromColor.b) * t,
            fromColor.a + (toColor.a - fromColor.a) * t
        );
    }

    function matugenColor(name) {
        return interpolateMatugenColor(
            matugenPaletteFrom[name],
            matugenPaletteTo[name],
            matugenColorProgress
        );
    }

    function currentMatugenPalette() {
        const current = {};
        const names = Object.keys(matugenPaletteFrom);
        for (let i = 0; i < names.length; ++i) {
            const name = names[i];
            current[name] = matugenColor(name);
        }
        return current;
    }

    function syncMatugenPaletteImmediately() {
        const palette = readMatugenPalette();
        matugenPaletteFrom = palette;
        matugenPaletteTo = palette;
        matugenColorProgress = 1.0;
        matugenColorTargetPending = false;
    }

    function startMatugenColorTransition() {
        if (!matugenColorTargetPending)
            return;

        matugenColorAnimation.stop();
        matugenColorProgress = 0.0;
        matugenColorDuration = transitionDuration;
        matugenColorTargetPending = false;
        matugenColorAnimation.start();
    }

    function handleMatugenPaletteChanged() {
        const targetPalette = readMatugenPalette();

        // Native image transitions do not use palette uniforms. Shader
        // transitions defer the color animation until their effect is ready.
        if (!shaderTransitionSelected) {
            syncMatugenPaletteImmediately();
            return;
        }

        if (waitingForImage || waitingForShader) {
            // Keep the original palette as the start point if Matugen reloads
            // more than once while images or the shader are still preparing.
            matugenPaletteTo = targetPalette;
            matugenColorTargetPending = true;
            return;
        }

        if (shaderRunning) {
            // If Matugen changes again mid-transition, start from the color
            // currently on screen and smoothly retarget to the newest palette.
            const currentPalette = currentMatugenPalette();
            matugenColorAnimation.stop();
            matugenPaletteFrom = currentPalette;
            matugenPaletteTo = targetPalette;
            matugenColorProgress = 0.0;
            matugenColorDuration = Math.max(
                100,
                Math.round(transitionDuration * Math.max(0.15, 1.0 - shaderProgress))
            );
            matugenColorAnimation.start();
            return;
        }

        syncMatugenPaletteImmediately();
    }

    Connections {
        target: Matugen

        function onPaletteChanged() {
            root.handleMatugenPaletteChanged();
        }
    }

    Connections {
        target: ShaderService

        function onCompilationFinished(shaderKey, success) {
            if (!root.waitingForShader || shaderKey !== WallpaperService.shaderKeyForTransition(root.activeTransition))
                return;

            if (success) {
                root.startShaderTransition();
            } else {
                root.waitingForShader = false;
                incomingImage.opacity = 0;
                fadeAnimation.start();
            }
        }
    }

    // Previous wallpaper.
    Image {
        id: outgoingImage

        x: 0
        y: 0
        width: root.width
        height: root.height

        source: root.outgoingSource

        fillMode: root.fillMode
        asynchronous: true
        cache: true
        smooth: root.smooth

        sourceSize: WallpaperService.maxWallpaperSourceSize

        visible: root.outgoingSource !== ""

        onStatusChanged: {
            if (!root.waitingForImage || !root.shaderTransitionSelected)
                return;
            if (status === Image.Ready || status === Image.Error)
                root.startTransition();
        }

        z: 0
    }

    // New wallpaper, with a clipping viewport for wipe transitions.
    Item {
        id: incomingViewport

        x: 0
        y: 0

        width: root.width * root.revealProgress
        height: root.height

        clip: true

        z: 1

        Image {
            id: incomingImage

            x: 0
            y: 0

            width: root.width
            height: root.height

            source: root.incomingSource

            fillMode: root.fillMode
            asynchronous: true
            cache: true
            smooth: root.smooth

            sourceSize: WallpaperService.maxWallpaperSourceSize

            onStatusChanged: {
                if (!root.waitingForImage)
                    return;
                if (status === Image.Ready) {
                    root.startTransition();
                } else if (status === Image.Error) {
                    root.finishTransition();
                }
            }
        }
    }

    Loader {
        id: transitionShaderLoader

        anchors.fill: parent
        z: 2
        active: root.shaderRunning && !!ShaderService.compiledShaders[WallpaperService.shaderKeyForTransition(root.activeTransition)]

        sourceComponent: Component {
            ShaderEffect {
                anchors.fill: parent

                // Image samplers expose the source texture independent of
                // the Image item's opacity. After completion, keep a valid
                // sampler bound even though the outgoing source is released.
                property var fromSource: root.shaderFrozen ? incomingImage : outgoingImage
                property var toSource: incomingImage
                property real progress: root.shaderProgress
                property real randomSeed: root.shaderRandomSeed
                property vector2d resolution: Qt.vector2d(Math.max(root.width, 1), Math.max(root.height, 1))
                property vector2d fromImageSize: Qt.vector2d(
                    Math.max(root.shaderFrozen ? incomingImage.implicitWidth : outgoingImage.implicitWidth, 1),
                    Math.max(root.shaderFrozen ? incomingImage.implicitHeight : outgoingImage.implicitHeight, 1)
                )
                property vector2d toImageSize: Qt.vector2d(Math.max(incomingImage.implicitWidth, 1), Math.max(incomingImage.implicitHeight, 1))

                property color matugenPrimary: root.matugenColor("primary")
                property color matugenSecondary: root.matugenColor("secondary")
                property color matugenTertiary: root.matugenColor("tertiary")
                property color matugenSurface: root.matugenColor("surface")
                property color matugenOnSurface: root.matugenColor("onSurface")
                property color matugenPrimaryContainer: root.matugenColor("primaryContainer")
                property color matugenOnPrimaryContainer: root.matugenColor("onPrimaryContainer")

                fragmentShader: ShaderService.compiledShaders[WallpaperService.shaderKeyForTransition(root.activeTransition)]
            }
        }
    }

    // ----------------------------------------
    // Animations
    // ----------------------------------------

    NumberAnimation {
        id: matugenColorAnimation
        target: root
        property: "matugenColorProgress"
        from: 0.0
        to: 1.0
        duration: Math.max(root.matugenColorDuration, 1)
        easing.type: Easing.InOutCubic
    }

    NumberAnimation {
        id: shaderAnimation
        target: root
        property: "shaderProgress"
        from: 0
        to: 1
        duration: root.transitionDuration
        // Each tile already uses smootherstep. A second global easing curve
        // compounds the slow start and leaves early tile seams hanging onscreen.
        onFinished: root.completeShaderTransition()
    }

    // Give the ShaderEffect one frame to initialize at progress 0 before
    // the actual animation starts.
    Timer {
        id: shaderWarmupTimer
        interval: 50
        repeat: false
        onTriggered: {
            if (root.shaderRunning && !root.shaderFrozen)
                shaderAnimation.start();
        }
    }

    // 0: Fade
    NumberAnimation {
        id: fadeAnimation
        target: incomingImage
        property: "opacity"
        to: 1
        duration: root.transitionDuration
        easing.type: Easing.InOutCubic
        onFinished: root.finishTransition()
    }

    // 1: Horizontal slide
    ParallelAnimation {
        id: horizontalAnimation

        NumberAnimation {
            target: outgoingImage
            property: "x"
            to: -root.width * 0.12
            duration: root.transitionDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: incomingImage
            property: "x"
            to: 0
            duration: root.transitionDuration
            easing.type: Easing.OutCubic
        }

        onFinished: root.finishTransition()
    }

    // 2: Vertical slide
    ParallelAnimation {
        id: verticalAnimation

        NumberAnimation {
            target: outgoingImage
            property: "y"
            to: -root.height * 0.12
            duration: root.transitionDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: incomingImage
            property: "y"
            to: 0
            duration: root.transitionDuration
            easing.type: Easing.OutCubic
        }

        onFinished: root.finishTransition()
    }

    // 3: Zoom
    ParallelAnimation {
        id: zoomAnimation

        NumberAnimation {
            target: outgoingImage
            property: "opacity"
            to: 0
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: outgoingImage
            property: "scale"
            to: 1.12
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: incomingImage
            property: "opacity"
            to: 1
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: incomingImage
            property: "scale"
            to: 1
            duration: root.transitionDuration
            easing.type: Easing.OutCubic
        }

        onFinished: root.finishTransition()
    }

    // 4: Wipe
    NumberAnimation {
        id: wipeAnimation

        target: root
        property: "revealProgress"

        to: 1

        duration: root.transitionDuration
        easing.type: Easing.InOutCubic

        onFinished: root.finishTransition()
    }

    //5. slide together to the right
    ParallelAnimation {
        id: slideTogetherRight
        NumberAnimation {
            target: incomingImage
            property: "x"
            from: -root.width
            to: 0
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }
        NumberAnimation {
            target: outgoingImage
            property: "x"
            to: root.width
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }
        onFinished: root.finishTransition()
    }
    //6. slide together to the left
    ParallelAnimation {
        id: slideTogetherLeft
        NumberAnimation {
            target: incomingImage
            property: "x"
            from: root.width
            to: 0
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }
        NumberAnimation {
            target: outgoingImage
            property: "x"
            from: 0
            to: -root.width
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }
        onFinished: root.finishTransition()
    }
    //7. slide together up
    ParallelAnimation {
        id: slideTogetherUp
        NumberAnimation {
            target: incomingImage
            property: "y"
            from: root.height
            to: 0
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }
        NumberAnimation {
            target: outgoingImage
            property: "y"
            from: 0
            to: -root.height
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }
        onFinished: root.finishTransition()
    }
    //8. slide together down
    ParallelAnimation {
        id: slideTogetherDown
        NumberAnimation {
            target: incomingImage
            property: "y"
            from: -root.height
            to: 0
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }
        NumberAnimation {
            target: outgoingImage
            property: "y"
            from: 0
            to: root.height
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }
        onFinished: root.finishTransition()
    }
}
