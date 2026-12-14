//WallpaperService.qml
pragma Singleton

import Quickshell
import QtQuick
import QtQuick.Dialogs
import Quickshell.Io
import qs

Singleton {
    id: root

    // Wallpaper state
    property string currentWallpaper: ""
    property string previousWallpaper: ""

    readonly property int transitionCount: 48 // IDs 0-47 are defined in widgets/Wallpaper.qml
    property int transitionType: 0
    property int transitionId: 0
    property int transitionDuration: Globals.animationTime * 4

    property string wallpaperDirPath: ""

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

    function logTransition(name: string): void {
        if (_loggedTransitionId === transitionId)
            return;

        _loggedTransitionId = transitionId;
        console.log("Wallpaper transition:", name);
    }

    Timer {
        id: deleteStalePaper
        interval: root.transitionDuration + 100
        onTriggered: {
            root.previousWallpaper = "";
        }
    }

    function chooseTransition() {
        let next = Math.floor(Math.random() * root.transitionCount);
        while (next == root.transitionType) {
            next = Math.floor(Math.random() * root.transitionCount);
        }
        root.transitionType = next;
    }

    onCurrentWallpaperChanged: {
        if (root._initialized && root.currentWallpaper !== root._lastWallpaper) {
            root.previousWallpaper = root._lastWallpaper;
            // Select one transition for ALL Wallpaper instances.
            root.chooseTransition();
            // Notify every Wallpaper instance.
            root.transitionId += 1;
            deleteStalePaper.restart();
        }
        root._lastWallpaper = root.currentWallpaper;
        Config.write("wallpaper-current", root.currentWallpaper);
        root.applyTheme();
    }

    onWallpaperDirPathChanged: {
        Config.write("wallpaper-directory", root.wallpaperDirPath);
    }

    Component.onCompleted: {
        let x = Config.read("wallpaper-current");
        root.currentWallpaper = x === undefined ? "" : x;
        root._lastWallpaper = root.currentWallpaper;

        x = Config.read("wallpaper-directory");
        root.wallpaperDirPath = x === undefined ? (Quickshell.env("HOME") || "") + "/Pictures/wallpapers" : x;
        root._initialized = true;
    }

    // Public API
    function setWallpaper(path: string): void {
        root.currentWallpaper = path;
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

    // Folder selection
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

        function onDarkModeChanged() {
            root.applyTheme();
        }
    }

    function applyTheme() {
        // Matugen requires an image source. Keep the existing palette when
        // no wallpaper has been selected instead of invoking it with "".
        if (!root.currentWallpaper)
            return;

        Quickshell.execDetached([Quickshell.shellDir + "/bin/applytheme.sh", root.currentWallpaper, Globals.darkMode ? "dark" : "light", Quickshell.shellDir]);
    }
}
