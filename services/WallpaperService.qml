//WallpaperService.qml
pragma Singleton

import Quickshell
import QtQuick
import QtQuick.Dialogs
import Quickshell.Io
import qs

Singleton {
    id: root

    property string currentWallpaper: ""
    onCurrentWallpaperChanged: {
        Config.write("wallpaper-current", root.currentWallpaper);
        root.applyTheme();
    }

    property string wallpaperDirPath: {}
    onWallpaperDirPathChanged: {
        Config.write("wallpaper-directory", root.wallpaperDirPath);
    }

    Component.onCompleted: {
        let x = Config.read("wallpaper-current");
        if (x === undefined) {
            currentWallpaper = "";
        } else {
            currentWallpaper = x;
        }
        x = Config.read("wallpaper-directory");
        if (x === undefined) {
            wallpaperDirPath = (Quickshell.env("HOME") || "") + "/Pictures/wallpapers";
        } else {
            wallpaperDirPath = x;
        }
    }

    property alias folderDialog: _folderDialog
    FolderDialog {
        id: _folderDialog
        title: "Select a Directory"
        onAccepted: {
            console.log("Selected folder URL:", selectedFolder);
            root.wallpaperDirPath = decodeURIComponent((new URL(selectedFolder)).pathname);
        }
    }

    function applyTheme() {
        Quickshell.execDetached([Quickshell.shellDir + "/bin/applytheme.sh", root.currentWallpaper, Globals.darkMode ? "dark" : "light", Quickshell.shellDir]);
    }
}
