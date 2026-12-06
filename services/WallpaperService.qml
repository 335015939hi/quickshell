//WallpaperService.qml
pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs

Singleton {
    id: root

    property string currentWallpaper: ""
    onCurrentWallpaperChanged: {
        Config.write("wallpaper-current", root.currentWallpaper);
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
}
