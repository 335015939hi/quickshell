import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

// Global wallpaper renderer.
//
// Add `Wallpaper { id: wallpaper }` under your ShellRoot.
//
// Public API:
//   wallpaper.setWallpaper(screenName, path)
//   wallpaper.setAll(path)
//   wallpaper.currentWallpaper()
//
// All monitors share the same wallpaper, stored in Globals.wallpaper.
Scope {
    id: root

    // ---------------------------------------------------------------------
    // Configuration
    // ---------------------------------------------------------------------

    property int transitionDuration: Globals.animationTime * 4

    // Used only when no saved wallpaper exists.
    // Empty means black.
    property string defaultWallpaper: ""

    // Every wallpaper change chooses one of these at random.
    property var transitionStyles: ["fade", "zoom-in", "zoom-out", "slide-left", "slide-right", "slide-up", "slide-down"]

    // ---------------------------------------------------------------------
    // Persistent global wallpaper state
    // ---------------------------------------------------------------------

    property bool stateLoaded: false

    FileView {
        id: stateFile
        path: Quickshell.statePath("wallpapers.json")
        blockLoading: true
        printErrors: false
    }

    function ensureStateLoaded() {
        if (stateLoaded)
            return;

        stateLoaded = true;

        try {
            const contents = stateFile.text().trim();

            if (contents === "") {
                Globals.wallpaper = "";
                return;
            }

            const parsed = JSON.parse(contents);

            if (typeof parsed !== "string")
                throw new Error("Expected a wallpaper path string");

            Globals.wallpaper = parsed;
        } catch (error) {
            console.warn("Wallpaper: could not restore saved wallpaper:", error);
            Globals.wallpaper = "";
        }
    }

    function rememberWallpaper(path) {
        ensureStateLoaded();

        const normalized = normalizePath(path);
        if (normalized === "")
            return;

        Globals.wallpaper = normalized;

        stateFile.setText(JSON.stringify(normalized, null, 2) + "\n");
    }

    function currentWallpaper() {
        ensureStateLoaded();
        return Globals.wallpaper || "";
    }

    // ---------------------------------------------------------------------
    // Path helpers
    // ---------------------------------------------------------------------

    function normalizePath(path) {
        let value = String(path ?? "").trim();

        if (value === "")
            return "";

        const home = Quickshell.env("HOME") || "";

        if (value === "~") {
            value = home;
        } else if (value.startsWith("~/")) {
            value = home + value.slice(1);
        }

        if (!value.startsWith("/")) {
            console.warn("Wallpaper: expected an absolute path or ~/ path, got:", value);
            return "";
        }

        return value;
    }

    function imageUrl(path) {
        // Encode individual path segments, preserving directory separators.
        return "file://" + path.split("/").map(segment => encodeURIComponent(segment)).join("/");
    }

    function pickTransition(previous) {
        const choices = transitionStyles.length > 0 ? transitionStyles : ["fade"];

        let available = choices;

        if (choices.length > 1)
            available = choices.filter(style => style !== previous);

        return available[Math.floor(Math.random() * available.length)];
    }

    // ---------------------------------------------------------------------
    // Public API
    // ---------------------------------------------------------------------

    // Change the wallpaper on every connected monitor.
    //
    // screenName is retained for compatibility with existing callers.
    function setWallpaper(screenName, path) {
        return setAll(path);
    }

    function setAll(path) {
        ensureStateLoaded();

        const normalized = normalizePath(path);

        if (normalized === "")
            return false;

        const instances = monitorWindows.instances;

        for (let i = 0; i < instances.length; ++i)
            instances[i].changeWallpaper(normalized);

        Globals.wallpaper = path;

        return true;
    }

    // Also expose the API through:
    //   qs ipc call wallpaper set <screenName> <path>
    //   qs ipc call wallpaper setAll <path>
    //   qs ipc call wallpaper current
    IpcHandler {
        target: "wallpaper"

        function set(screenName: string, path: string): bool {
            return root.setWallpaper(screenName, path);
        }

        function setAll(path: string): bool {
            return root.setAll(path);
        }

        function current(): string {
            return root.currentWallpaper();
        }
    }

    // ---------------------------------------------------------------------
    // One background layer-shell window per monitor
    // ---------------------------------------------------------------------

    Variants {
        id: monitorWindows
        model: Quickshell.screens

        PanelWindow {
            id: monitorWindow

            required property var modelData
            readonly property string monitorName: modelData.name

            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs-wallpaper-" + monitorName

            focusable: false
            exclusionMode: ExclusionMode.Ignore
            color: "black"

            // The currently visible and next-to-load layers swap roles
            // after each transition.
            property Item frontLayer: imageLayerA
            property Item backLayer: imageLayerB

            property string currentPath: ""
            property string pendingPath: ""
            property string initialPath: ""
            property bool initialChangeShouldPersist: false
            property string transitionPath: ""
            property string previousTransition: ""

            // -----------------------------------------------------------------
            // Image layer helpers
            // -----------------------------------------------------------------

            function imageForLayer(layer) {
                return layer === imageLayerA ? imageA : imageB;
            }

            function imageStatus(layer) {
                return imageForLayer(layer).status;
            }

            function setLayerSource(layer, path) {
                imageForLayer(layer).source = path === "" ? "" : root.imageUrl(path);
            }

            // -----------------------------------------------------------------
            // Initial image loading
            // -----------------------------------------------------------------

            function loadInitial(path, persistAfterLoad) {
                initialPath = path;
                initialChangeShouldPersist = persistAfterLoad;
                pendingPath = "";

                frontLayer.x = 0;
                frontLayer.y = 0;
                frontLayer.scale = 1;
                frontLayer.opacity = 1;
                frontLayer.z = 1;

                backLayer.x = 0;
                backLayer.y = 0;
                backLayer.scale = 1;
                backLayer.opacity = 0;
                backLayer.z = 0;

                currentPath = path;

                setLayerSource(frontLayer, path);

                if (imageStatus(frontLayer) === Image.Ready)
                    handleImageStatus(frontLayer, Image.Ready);
            }

            // -----------------------------------------------------------------
            // Image loading status
            // -----------------------------------------------------------------

            function handleImageStatus(layer, status) {
                // Ignore stale status notifications.
                if (imageStatus(layer) !== status)
                    return;

                if (status === Image.Error) {
                    if (layer === backLayer && pendingPath !== "") {
                        console.warn("Wallpaper: failed to load", pendingPath, "on", monitorName);

                        pendingPath = "";
                    } else if (layer === frontLayer && initialPath !== "") {
                        console.warn("Wallpaper: failed to load initial wallpaper", initialPath, "on", monitorName);

                        initialPath = "";
                        initialChangeShouldPersist = false;
                        currentPath = "";
                    }

                    return;
                }

                if (status !== Image.Ready)
                    return;

                // Initial image finished loading.
                if (layer === frontLayer && initialPath !== "") {
                    const path = initialPath;
                    const shouldPersist = initialChangeShouldPersist;

                    initialPath = "";
                    initialChangeShouldPersist = false;
                    currentPath = path;

                    if (shouldPersist)
                        root.rememberWallpaper(path);

                    return;
                }

                // Incoming transition image finished loading.
                if (layer === backLayer && pendingPath !== "")
                    startTransition();
            }

            // -----------------------------------------------------------------
            // Wallpaper changes
            // -----------------------------------------------------------------

            function changeWallpaper(path) {
                if (path === currentPath && pendingPath === "" && transitionPath === "") {
                    return true;
                }

                if (path === pendingPath || path === transitionPath) {
                    return true;
                }

                // Settle an in-flight animation before starting another.
                if (transitionAnimation.running) {
                    transitionAnimation.stop();
                    finishTransition();
                }

                // Replace an image that is still loading instead of
                // transitioning from an empty layer.
                if (initialPath !== "") {
                    loadInitial(path, true);
                    return true;
                }

                // First wallpaper on this monitor.
                if (currentPath === "") {
                    loadInitial(path, true);
                    return true;
                }

                pendingPath = path;

                backLayer.x = 0;
                backLayer.y = 0;
                backLayer.scale = 1;
                backLayer.opacity = 0;
                backLayer.z = 2;

                setLayerSource(backLayer, path);

                if (imageStatus(backLayer) === Image.Ready)
                    startTransition();

                return true;
            }

            // -----------------------------------------------------------------
            // Animation helpers
            // -----------------------------------------------------------------

            function configureAnimation(animation, target, from, to) {
                animation.target = target;
                animation.from = from;
                animation.to = to;
                animation.duration = root.transitionDuration;
            }

            function startTransition() {
                if (pendingPath === "" || imageStatus(backLayer) !== Image.Ready) {
                    return;
                }

                const style = root.pickTransition(previousTransition);
                previousTransition = style;

                const outgoing = frontLayer;
                const incoming = backLayer;

                const width = scene.width;
                const height = scene.height;

                const isSlide = style.startsWith("slide-");

                let outgoingX = 0;
                let outgoingY = 0;
                let incomingX = 0;
                let incomingY = 0;

                if (style === "slide-left") {
                    outgoingX = -width;
                    incomingX = width;
                } else if (style === "slide-right") {
                    outgoingX = width;
                    incomingX = -width;
                } else if (style === "slide-up") {
                    outgoingY = -height;
                    incomingY = height;
                } else if (style === "slide-down") {
                    outgoingY = height;
                    incomingY = -height;
                }

                let outgoingScale = 1;
                let incomingScale = 1;

                if (style === "zoom-in") {
                    outgoingScale = 0.96;
                    incomingScale = 1.16;
                } else if (style === "zoom-out") {
                    outgoingScale = 1.06;
                    incomingScale = 0.84;
                }

                outgoing.z = 1;
                incoming.z = 2;

                configureAnimation(outgoingOpacity, outgoing, 1, isSlide ? 1 : 0);

                configureAnimation(incomingOpacity, incoming, isSlide ? 1 : 0, 1);

                configureAnimation(outgoingXAnimation, outgoing, 0, outgoingX);

                configureAnimation(incomingXAnimation, incoming, incomingX, 0);

                configureAnimation(outgoingYAnimation, outgoing, 0, outgoingY);

                configureAnimation(incomingYAnimation, incoming, incomingY, 0);

                configureAnimation(outgoingScaleAnimation, outgoing, 1, outgoingScale);

                configureAnimation(incomingScaleAnimation, incoming, incomingScale, 1);

                transitionPath = pendingPath;
                pendingPath = "";

                currentPath = transitionPath;

                // Persist the global wallpaper path.
                root.rememberWallpaper(transitionPath);

                transitionAnimation.start();
            }

            function finishTransition() {
                if (transitionPath === "")
                    return;

                const oldFront = frontLayer;

                frontLayer = backLayer;
                backLayer = oldFront;

                frontLayer.x = 0;
                frontLayer.y = 0;
                frontLayer.scale = 1;
                frontLayer.opacity = 1;
                frontLayer.z = 1;

                backLayer.x = 0;
                backLayer.y = 0;
                backLayer.scale = 1;
                backLayer.opacity = 0;
                backLayer.z = 0;

                setLayerSource(backLayer, "");

                transitionPath = "";
            }

            // -----------------------------------------------------------------
            // Image rendering
            // -----------------------------------------------------------------

            Item {
                id: scene

                anchors.fill: parent
                clip: true

                Item {
                    id: imageLayerA

                    x: 0
                    y: 0
                    width: scene.width
                    height: scene.height

                    opacity: 1
                    z: 1

                    Image {
                        id: imageA

                        anchors.fill: parent

                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                        smooth: true

                        sourceSize: Qt.size(Math.ceil(scene.width * Screen.devicePixelRatio), Math.ceil(scene.height * Screen.devicePixelRatio))

                        onStatusChanged: monitorWindow.handleImageStatus(imageLayerA, status)
                    }
                }

                Item {
                    id: imageLayerB

                    x: 0
                    y: 0
                    width: scene.width
                    height: scene.height

                    opacity: 0
                    z: 0

                    Image {
                        id: imageB

                        anchors.fill: parent

                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                        smooth: true

                        sourceSize: Qt.size(Math.ceil(scene.width * Screen.devicePixelRatio), Math.ceil(scene.height * Screen.devicePixelRatio))

                        onStatusChanged: monitorWindow.handleImageStatus(imageLayerB, status)
                    }
                }
            }

            // -----------------------------------------------------------------
            // Transition animation
            // -----------------------------------------------------------------

            ParallelAnimation {
                id: transitionAnimation

                onFinished: monitorWindow.finishTransition()

                NumberAnimation {
                    id: outgoingOpacity
                    property: "opacity"
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    id: incomingOpacity
                    property: "opacity"
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    id: outgoingXAnimation
                    property: "x"
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    id: incomingXAnimation
                    property: "x"
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    id: outgoingYAnimation
                    property: "y"
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    id: incomingYAnimation
                    property: "y"
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    id: outgoingScaleAnimation
                    property: "scale"
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    id: incomingScaleAnimation
                    property: "scale"
                    easing.type: Easing.InOutCubic
                }
            }

            // -----------------------------------------------------------------
            // Startup restoration
            // -----------------------------------------------------------------

            Component.onCompleted: {
                root.ensureStateLoaded();

                const saved = root.normalizePath(Globals.wallpaper || "");

                const fallback = root.normalizePath(root.defaultWallpaper);

                const initial = saved !== "" ? saved : fallback;

                if (initial !== "")
                    loadInitial(initial, false);
            }
        }
    }
}
