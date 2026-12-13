pragma Singleton

import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io
import qs.services

Singleton {
    id: root

    property date currentTime: new Date()

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true

        onTriggered: currentTime = new Date()
    }

    //some global UI constants
    property int animationTime: 250
    property int spacing: 8

    function rotateHue(color, degrees) {
        return Qt.hsva(((color.hsvHue + degrees) % 360) / 360, color.hsvSaturation, color.hsvValue, color.a);
    }

    property string wallpaper: ""
    property bool darkMode: true
    Process {
        id: darkModeProcGet
        command: ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const value = this.text.trim().replace(/^['"]|['"]$/g, "");
                if (value === "prefer-dark")
                    root.darkMode = true;
                else if (value === "prefer-light")
                    root.darkMode = false;
            }
        }
    }
    Process {
        id: darkModeProcSet
        running: false
        onExited: {
            Quickshell.execDetached(["applytheme.sh", root.wallpaper]);
        }
    }
    onDarkModeChanged: {
        const scheme = root.darkMode ? "prefer-dark" : "prefer-light";
        darkModeProcSet.exec(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", scheme]);
    }
    onWallpaperChanged: {
        Quickshell.execDetached(["applytheme.sh", root.wallpaper]);
    }

    //suspend hiding all slides. decrement this when mouse leaves slide
    property bool globalSuspendSlideAutohide: false
    property int suspendBrightnessChangePopup: 0
    property int suspendAudioChangePopup: 0
    property int suspendNotificationPopup: 0

    //reset the brightness to previous value when changing power profiles
    property bool brightnessResetOnProfileChange: true

    //screen is locked. needed for idle service
    property bool screenLocked: false

    Component.onCompleted: {
        let x;
        x = Config.read("animation-time");
        if (Number.isSafeInteger(x) && x >= 0 && x <= 10000)
            root.animationTime = x;

        x = Config.read("spacing");
        if (Number.isSafeInteger(x) && x >= 0 && x <= 128)
            root.spacing = x;
    }
}
