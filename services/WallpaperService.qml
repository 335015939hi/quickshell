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

    // Shared transition configuration
    // 0 = fade
    // 1 = horizontal slide
    // 2 = vertical slide
    // 3 = zoom
    // 4 = wipe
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

    Timer {
        id: deleteStalePaper
        interval: root.transitionDuration + 100
        onTriggered: {
            root.previousWallpaper = "";
        }
    }

    function chooseTransition() {
        let next = Math.floor(Math.random() * 5);
        while (next == root.transitionType) {
            next = Math.floor(Math.random() * 5);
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
            console.log("Selected folder URL:", selectedFolder);
            root.wallpaperDirPath = decodeURIComponent(new URL(selectedFolder).pathname);
        }
    }

    function applyTheme() {
        Quickshell.execDetached([Quickshell.shellDir + "/bin/applytheme.sh", root.currentWallpaper, Globals.darkMode ? "dark" : "light", Quickshell.shellDir]);
    }
}
