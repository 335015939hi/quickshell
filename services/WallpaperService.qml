// WallpaperService.qml
pragma Singleton

import Quickshell
import QtQuick
import QtQuick.Dialogs
import Quickshell.Io
import qs

Singleton {
    id: root

    // Wallpaper transition catalog.
    readonly property int builtInTransitionCount: 9
    readonly property var transitionNames: ["crossfade", "slide-horizontal", "slide-vertical", "zoom", "wipe-left-to-right", "slide-together-right", "slide-together-left", "slide-together-up", "slide-together-down", "circular-reveal", "noise-dissolve", "vertical-blinds", "ripple", "pixel-dissolve", "swirl", "checkerboard", "starburst", "horizontal-blinds", "luma-reveal-old-bright", "luma-reveal-old-dark", "luma-reveal-old-red", "luma-reveal-old-green", "luma-reveal-old-blue", "luma-reveal-next-bright", "luma-reveal-next-dark", "luma-reveal-next-red", "luma-reveal-next-green", "luma-reveal-next-blue", "center-horizontal", "center-vertical", "random-tiles", "matugen-ribbon", "aurora-curtain", "hex-mosaic", "burn", "kaleidoscope", "rgb-split", "shatter", "outline-dissolve", "random-3d-flip", "cube-rotation", "rack-focus", "fracture", "moire-interference", "gravity", "glassy-refraction", "risograph", "blueprint-morph"]
    readonly property int transitionCount: transitionNames.length

    // Wallpaper state
    property string currentWallpaper: ""
    property string previousWallpaper: ""
    property int transitionType: -1
    property int transitionId: 0
    property int transitionDuration: Globals.animationTime * 16
    property string wallpaperDirPath: ""
    property int shuffleIntervalSeconds: 0
    property int shuffleIntervalSecondsLockScreen: 0
    property var _wallpaperList: []
    property string wallpaperScanError: ""

    // Transition preferences are persisted as a JSON string because Config
    // intentionally stores only scalar values. Unknown names are retained so
    // settings survive temporary removal or reordering of a transition.
    property var disabledTransitionNames: []
    readonly property var enabledTransitionNames: {
        const result = [];
        for (let i = 0; i < transitionNames.length; ++i) {
            if (disabledTransitionNames.indexOf(transitionNames[i]) === -1)
                result.push(transitionNames[i]);
        }
        return result;
    }

    readonly property size maxWallpaperSourceSize: {
        let maxWidth = 1;
        let maxHeight = 1;

        for (let i = 0; i < Quickshell.screens.length; i++) {
            const screen = Quickshell.screens[i];
            const dpr = screen.devicePixelRatio;

            maxWidth = Math.max(maxWidth, Math.ceil(screen.width * dpr));
            maxHeight = Math.max(maxHeight, Math.ceil(screen.height * dpr));
        }

        return Qt.size(maxWidth, maxHeight);
    }

    // Internal initialization state
    property string _lastWallpaper: ""
    property bool _initialized: false
    property int _loggedTransitionId: -1

    function isTransitionEnabled(transitionId: int): bool {
        if (transitionId < 0 || transitionId >= root.transitionCount)
            return false;
        return root.disabledTransitionNames.indexOf(root.transitionNames[transitionId]) === -1;
    }

    function _saveTransitionPreferences(): void {
        Config.write("wallpaper-disabled-transitions", JSON.stringify(root.disabledTransitionNames));
    }

    function setTransitionEnabled(transitionId: int, enabled: bool): void {
        if (transitionId < 0 || transitionId >= root.transitionCount)
            return;

        const name = root.transitionNames[transitionId];
        let disabled = root.disabledTransitionNames.slice();
        const index = disabled.indexOf(name);

        if (enabled && index !== -1)
            disabled.splice(index, 1);
        else if (!enabled && index === -1)
            disabled.push(name);

        root.disabledTransitionNames = disabled;
        root._saveTransitionPreferences();
    }

    function setAllTransitionsEnabled(enabled: bool): void {
        root.disabledTransitionNames = enabled ? [] : root.transitionNames.slice();
        root._saveTransitionPreferences();
    }

    function isShaderTransition(transitionId: int): bool {
        return transitionId >= root.builtInTransitionCount && transitionId < root.transitionCount;
    }

    function shaderKeyForTransition(transitionId: int): string {
        if (!root.isShaderTransition(transitionId))
            return "";
        return "wallpaper-" + root.transitionNames[transitionId];
    }

    function shaderSourceForTransition(transitionId: int): string {
        if (!root.isShaderTransition(transitionId))
            return "";
        return Quickshell.shellDir + "/shaders/wallpaper/" + root.transitionNames[transitionId] + ".frag";
    }

    function logTransition(transitionId: int): void {
        if (root._loggedTransitionId === root.transitionId)
            return;

        root._loggedTransitionId = root.transitionId;
        console.log("Wallpaper transition:", root.transitionNames[transitionId] || ("unknown-" + transitionId));
    }

    Timer {
        id: deleteStalePaper
        interval: root.transitionDuration + 100
        onTriggered: {
            root.previousWallpaper = "";
        }
    }

    Timer {
        id: wallpaperShuffleTimer
        interval: (Globals.screenLocked ? root.shuffleIntervalSecondsLockScreen : root.shuffleIntervalSeconds) * 1000
        repeat: true
        running: root._initialized && root.shuffleIntervalSeconds > 0 && root._wallpaperList.length > 1
        onTriggered: root.shuffleWallpaper()
    }

    Process {
        id: wallpaperScanner
        command: ["find", "-L", root.wallpaperDirPath, "-maxdepth", "1", "-type", "f"]

        stdout: StdioCollector {
            onStreamFinished: {
                root._wallpaperList = root._parseWallpaperFiles(text);
                root.wallpaperScanError = "";
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                root.wallpaperScanError = text.trim();
            }
        }
    }

    function chooseTransition(): void {
        const enabled = [];
        for (let i = 0; i < root.transitionCount; ++i) {
            if (root.isTransitionEnabled(i))
                enabled.push(i);
        }

        // Transition 0 is the guaranteed fallback, even if it is disabled.
        if (enabled.length === 0) {
            root.transitionType = 0;
            return;
        }

        // Avoid repeating the previous transition when another option exists.
        const candidates = enabled.length > 1 ? enabled.filter(id => id !== root.transitionType) : enabled;
        root.transitionType = candidates[Math.floor(Math.random() * candidates.length)];
    }

    onCurrentWallpaperChanged: {
        if (root._initialized && root.currentWallpaper !== root._lastWallpaper) {
            root.previousWallpaper = root._lastWallpaper;
            root.chooseTransition();
            root.transitionId += 1;
            deleteStalePaper.restart();
            if (root.shuffleIntervalSeconds > 0 && root._wallpaperList.length > 1)
                wallpaperShuffleTimer.restart();
        }
        root._lastWallpaper = root.currentWallpaper;
        Config.write("wallpaper-current", root.currentWallpaper);
        root.applyTheme();
    }

    onWallpaperDirPathChanged: {
        Config.write("wallpaper-directory", root.wallpaperDirPath);
        if (root._initialized)
            root._scanWallpapers();
    }

    onShuffleIntervalSecondsChanged: {
        if (!root._initialized)
            return;
        Config.write("wallpaper-shuffle-interval-seconds", root.shuffleIntervalSeconds);
        if (!Globals.screenLocked && root.shuffleIntervalSeconds > 0 && root._wallpaperList.length > 1)
            wallpaperShuffleTimer.restart();
    }
    onShuffleIntervalSecondsLockScreenChanged: {
        if (!root._initialized)
            return;
        Config.write("wallpaper-shuffle-interval-seconds-lock-screen", root.shuffleIntervalSecondsLockScreen);
        if (Globals.screenLocked && root.shuffleIntervalSeconds > 0 && root._wallpaperList.length > 1)
            wallpaperShuffleTimer.restart();
    }

    Component.onCompleted: {
        const savedDisabledTransitions = Config.read("wallpaper-disabled-transitions");
        if (typeof savedDisabledTransitions === "string" && savedDisabledTransitions.trim() !== "") {
            try {
                const parsed = JSON.parse(savedDisabledTransitions);
                if (Array.isArray(parsed))
                    root.disabledTransitionNames = parsed.filter(name => typeof name === "string");
                else
                    console.warn("WallpaperService: invalid disabled-transition config");
            } catch (e) {
                console.error("WallpaperService: failed to parse disabled transitions:", e);
            }
        }

        let x = Config.read("wallpaper-current");
        root.currentWallpaper = x === undefined ? "" : x;
        root._lastWallpaper = root.currentWallpaper;

        x = Config.read("wallpaper-directory");
        root.wallpaperDirPath = x === undefined ? (Quickshell.env("HOME") || "") + "/Pictures/wallpapers" : x;

        x = Config.read("wallpaper-shuffle-interval-seconds");
        if (Number.isSafeInteger(x) && x >= 0 && x <= 2147483)
            root.shuffleIntervalSeconds = x;

        x = Config.read("wallpaper-shuffle-interval-seconds-lock-screen");
        if (Number.isSafeInteger(x) && x >= 0 && x <= 2147483)
            root.shuffleIntervalSecondsLockScreen = x;

        root._initialized = true;
        root._scanWallpapers();
    }

    // Public API
    function listWallpapers(): var {
        return root._wallpaperList.slice();
    }

    function _parseWallpaperFiles(output: string): var {
        const extensions = ["avif", "bmp", "gif", "jpeg", "jpg", "jxl", "png", "svg", "tif", "tiff", "webp"];
        const files = output.split("\n").map(path => path.replace(/\r$/, "")).filter(path => path.length > 0).filter(path => {
            const name = path.split("/").pop();
            const dot = name.lastIndexOf(".");
            return dot >= 0 && extensions.includes(name.slice(dot + 1).toLowerCase());
        });
        files.sort((a, b) => a.localeCompare(b, undefined, {
                numeric: true,
                sensitivity: "base"
            }));
        return files;
    }

    function _scanWallpapers(): void {
        root.wallpaperScanError = "";
        wallpaperScanner.running = false;
        wallpaperScanner.running = true;
    }

    function setWallpaper(path: string): void {
        root.currentWallpaper = path;
    }

    function shuffleWallpaper(): void {
        const candidates = root._wallpaperList.filter(path => path !== root.currentWallpaper);
        if (candidates.length === 0)
            return;

        const index = Math.floor(Math.random() * candidates.length);
        root.setWallpaper(candidates[index]);
    }

    // IPC
    IpcHandler {
        target: "wallpaper"

        function get(): string {
            return root.currentWallpaper;
        }

        function set(path: string): void {
            root.setWallpaper(path);
        }
    }

    property alias folderDialog: _folderDialog

    FolderDialog {
        id: _folderDialog
        title: "Select a Directory"

        onAccepted: {
            root.wallpaperDirPath = decodeURIComponent(new URL(selectedFolder).pathname);
        }
    }

    Connections {
        target: Globals

        function onScreenLockChanged() {
            shuffleTimer.restart();
        }

        function onDarkModeChanged() {
            root.applyTheme();
        }
    }

    function applyTheme(): void {
        if (!root.currentWallpaper)
            return;

        Quickshell.execDetached([Quickshell.shellDir + "/bin/applytheme.sh", root.currentWallpaper, Globals.darkMode ? "dark" : "light", Quickshell.shellDir]);
    }
}
