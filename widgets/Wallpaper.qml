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
        fadeAnimation.stop();
        horizontalAnimation.stop();
        verticalAnimation.stop();
        zoomAnimation.stop();
        wipeAnimation.stop();
        slideTogetherRight.stop();
        slideTogetherDown.stop();
        slideTogetherUp.stop();
        slideTogetherLeft.stop();
        zoomThroughAnimation.stop();
        shaderAnimation.stop();
        shaderWarmupTimer.stop();
        shaderHandoffAnimation.stop();
        shaderHandoff = false;
        shaderHandoffProgress = 0;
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
        stopAnimations();

        waitingForImage = false;
        waitingForShader = false;

        activeTransition = WallpaperService.transitionType;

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

        // ShaderEffectSource must not capture an outgoing Image that is still
        // decoding. Otherwise the first rendered frames can contain stale or
        // partially updated image data.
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
        case 9:
            incomingImage.opacity = 0;
            incomingImage.scale = 0.78;
            zoomThroughAnimation.start();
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
        shaderHandoff = false;
        shaderHandoffProgress = 0;

        // Activate the effect at its exact first-frame state before advancing
        // progress. This gives the scene graph time to populate both textures.
        shaderRunning = true;
        shaderWarmupTimer.start();
    }

    function beginShaderHandoff() {
        if (!shaderRunning || shaderHandoff)
            return;

        // Hold the exact destination frame while the shader layer is blended
        // into the regular Image item. This avoids a one-frame brightness pop
        // when the shader-captured texture is replaced by direct image output.
        shaderProgress = 1.0;
        shaderHandoff = true;
        shaderHandoffProgress = 0;
        shaderHandoffAnimation.start();
    }

    // Remove the outgoing image after the animation and its visual handoff.
    function finishTransition() {
        waitingForImage = false;
        waitingForShader = false;
        shaderWarmupTimer.stop();
        shaderRunning = false;
        shaderHandoff = false;
        shaderHandoffProgress = 0;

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
    property bool shaderHandoff: false
    property real shaderHandoffProgress: 0
    property real shaderProgress: 0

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

    ShaderEffectSource {
        id: outgoingTexture
        anchors.fill: parent
        sourceItem: root.shaderRunning ? outgoingImage : null
        hideSource: root.shaderRunning && !root.shaderHandoff
        live: true
        visible: false
    }

    ShaderEffectSource {
        id: incomingTexture
        anchors.fill: parent
        sourceItem: root.shaderRunning ? incomingImage : null
        hideSource: root.shaderRunning && !root.shaderHandoff
        live: true
        visible: false
    }

    Loader {
        id: transitionShaderLoader

        anchors.fill: parent
        z: 2
        opacity: 1.0 - root.shaderHandoffProgress
        active: root.shaderRunning && !!ShaderService.compiledShaders[WallpaperService.shaderKeyForTransition(root.activeTransition)]

        sourceComponent: Component {
            ShaderEffect {
                anchors.fill: parent

                property var fromSource: outgoingTexture
                property var toSource: incomingTexture
                property real progress: root.shaderProgress
                property vector2d resolution: Qt.vector2d(Math.max(root.width, 1), Math.max(root.height, 1))

                property color matugenPrimary: Matugen.primary
                property color matugenSecondary: Matugen.secondary
                property color matugenTertiary: Matugen.tertiary
                property color matugenSurface: Matugen.surface_container
                property color matugenOnSurface: Matugen.on_surface

                fragmentShader: ShaderService.compiledShaders[WallpaperService.shaderKeyForTransition(root.activeTransition)]
            }
        }
    }

    // ----------------------------------------
    // Animations
    // ----------------------------------------

    ParallelAnimation {
        id: zoomThroughAnimation

        NumberAnimation {
            target: outgoingImage
            property: "scale"
            to: 1.16
            duration: root.transitionDuration
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: outgoingImage
            property: "opacity"
            to: 0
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

        NumberAnimation {
            target: incomingImage
            property: "opacity"
            to: 1
            duration: root.transitionDuration
            easing.type: Easing.OutCubic
        }

        onFinished: root.finishTransition()
    }

    NumberAnimation {
        id: shaderAnimation
        target: root
        property: "shaderProgress"
        from: 0
        to: 1
        duration: root.transitionDuration
        easing.type: Easing.InOutCubic
        onFinished: root.beginShaderHandoff()
    }

    // Give ShaderEffectSource and the ShaderEffect one frame to initialize
    // at progress 0 before the actual animation starts.
    Timer {
        id: shaderWarmupTimer
        interval: 50
        repeat: false
        onTriggered: {
            if (root.shaderRunning && !root.shaderHandoff)
                shaderAnimation.start();
        }
    }

    // Crossfade from the shader's exact destination frame to the ordinary
    // incoming Image. The image is unhidden behind the shader during this.
    ParallelAnimation {
        id: shaderHandoffAnimation

        NumberAnimation {
            target: root
            property: "shaderHandoffProgress"
            from: 0
            to: 1
            duration: 160
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: incomingImage
            property: "opacity"
            from: 0
            to: 1
            duration: 160
            easing.type: Easing.OutCubic
        }

        onFinished: root.finishTransition()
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
