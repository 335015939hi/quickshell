pragma Singleton

import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io

Singleton {
    id: root
    property int brightnessValue: -1
    property bool brightnessChanged: true
    Process {
        id: brightnessGet
        running: root.brightnessChanged
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.brightnessChanged = false;
                const line = text.trim().split(/\r?\n/)[0];
                const fields = line ? line.split(",") : [];
                // brightnessctl -m: device,class,current,percentage,max
                if (fields.length < 4 || !fields[3]) {
                    root.brightnessValue = -1;
                    console.warn("brightnessctl returned no usable device data:", text.trim());
                    return;
                }
                let p = Number(fields[3].replace("%", ""));
                if (Number.isFinite(p)) {
                    // Let observers distinguish the first hardware read from
                    // an actual brightness adjustment.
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
        command: ["brightnessctl", "s", newBrightness]
        onExited: function (exitCode, exitStatus) {
            if (exitCode === 0) {
                root.brightnessChanged = true;
            } else {
                console.warn("brightnessctl failed:", exitCode);
            }
        }
    }
    IpcHandler {
        target: "brightness"
        function set(v: string) {
            // Process.exec restarts an in-flight setter, so rapid slider updates
            // do not get silently discarded while running is already true.
            brightnessSet.exec(["brightnessctl", "s", v]);
        }
    }
}
