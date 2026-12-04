import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick.Layouts
import QtQuick
import qs
import qs.services

RowLayout {
    id: root
    property bool suspendAudioChangePopup: true

    IconButton {
        id: icon
        icon: {
            let v = AudioService.volume;
            if (AudioService.muted || v === 0) {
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
        checked: !AudioService.muted
        onCheck: function () {
            AudioService.muted = !AudioService.muted;
        }
    }
    Item {
        width: Globals.spacing
    }
    Slider {
        Layout.fillWidth: true
        height: icon.height / 2
        progress: AudioService.muted ? 0 : AudioService.volume * 100
        start: 0
        end: 100
        changeValue: function (v) {
            AudioService.volume = v / 100;
            AudioService.muted = v == 0;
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
