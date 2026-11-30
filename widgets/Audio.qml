import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick.Layouts
import QtQuick
import qs

RowLayout {
    id: root
    property string brightnessDevice: "*"

    readonly property var audio: Pipewire.defaultAudioSink.audio

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    IconButton {
        id: icon
        icon: {
            let v = root.audio.volume;
            if (root.audio.muted || v === 0) {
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
        checked: !root.audio.muted
        onCheck: function () {
            root.audio.muted = !root.audio.muted;
        }
    }
    Item {
        width: Globals.spacing
    }
    Slider {
        Layout.fillWidth: true
        height: icon.height / 2
        progress: root.audio.muted ? 0 : root.audio.volume * 100
        start: 0
        end: 100
        changeValue: function (v) {
            root.audio.volume = v / 100;
            root.audio.muted = v == 0;
        }
    }
}
