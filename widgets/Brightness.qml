import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import QtQuick
import qs

RowLayout {
    id: root
    property string brightnessDevice: "*"

    IconButton {
        id: icon
        icon: "brightness-high-symbolic"
    }
    Item {
        width: Globals.spacing
    }
    Slider {
        Layout.fillWidth: true
        height: icon.height / 2
        progress: root.brightnessValue
        start: 0
        end: 100
        changeValue: function (v) {
            brightnessSet.newBrightness = v + "%";
            brightnessSet.running = true;
        }
    }

    property int brightnessValue: -1

    Process {
        id: brightnessGet
        running: false
        command: ["brightnessctl", "-d", root.brightnessDevice, "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim().split(/\r?\n/)[0];
                const fields = line ? line.split(",") : [];

                // brightnessctl -m:
                // device,class,current,percentage,max
                let p = Number(fields[3].replace("%", ""));
                if (Number.isFinite(p)) {
                    root.brightnessValue = p;
                } else {
                    console.warn("Failed to read brightness:", text);
                    return;
                }
            }
        }
    }
    Process {
        id: brightnessSet
        property string newBrightness: ""
        running: false
        command: ["brightnessctl", "-d", root.brightnessDevice, "s", newBrightness]
        onExited: function (exitCode, exitStatus) {
            if (exitCode === 0) {
                brightnessGet.running = true;
            } else {
                console.warn("brightnessctl failed:", exitCode);
            }
        }
    }
    Component.onCompleted: {
        brightnessGet.running = true;
    }
}
