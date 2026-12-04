import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import QtQuick
import qs
import qs.services

RowLayout {
    id: root
    property string brightnessDevice: "*"
    property bool suspendBrightnessChangePopup: true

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
        progress: BrightnessService.brightnessValue
        start: 0
        end: 100
        changeValue: function (v) {
            setter.value = v + "%";
            setter.running = true;
        }
    }
    Process {
        id: setter
        property string value: ""
        command: ["qs", "ipc", "call", "brightness", "set", value]
        running: false
    }
    Component.onCompleted: {
        if (root.suspendBrightnessChangePopup)
            Globals.suspendBrightnessChangePopup++;
    }
    Component.onDestruction: {
        if (root.suspendBrightnessChangePopup)
            Globals.suspendBrightnessChangePopup--;
    }
}
