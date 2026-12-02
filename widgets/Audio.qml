import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick.Layouts
import QtQuick
import qs

RowLayout {
    id: root
    property string brightnessDevice: "*"
    property bool suspendAudioChangePopup: true

    IconButton {
        id: icon
        icon: {
            let v = Globals.audioVolume;
            if (Globals.audioMuted || v === 0) {
                return "audio-volume-muted";
            } else if (v <= 0.333) {
                return "audio-volume-low";
            } else if (v <= .667) {
                return "audio-volume-medium";
            } else if (v <= 1) {
                return "audio-volume-high";
            }
            return "audio-volume-high-danger";
        }
    }
    ToggleSwitch {
        checked: !Globals.audioMuted
        onCheck: function () {
            Globals.audioMuted = !Globals.audioMuted;
        }
    }
    Item {
        width: Globals.spacing
    }
    Slider {
        Layout.fillWidth: true
        height: icon.height / 2
        progress: Globals.audioMuted ? 0 : Globals.audioVolume * 100
        start: 0
        end: 100
        changeValue: function (v) {
            Globals.audioVolume = v / 100;
            Globals.audioMuted = v == 0;
        }
    }
    Component.onCompleted: {
        if (root.suspendAudioChangePopup)
            Globals.suspendAudioChangePopup++;
    }
    Component.onDestruction: {
        if (root.suspendAudioChangePopup)
            Globals.suspendAudioChangePopup--;
    }
}
