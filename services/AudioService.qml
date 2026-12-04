pragma Singleton

import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io

Singleton {
    //audio
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }
    readonly property var audio: Pipewire.defaultAudioSink.audio
    property bool muted: audio.muted
    property real volume: audio.volume
}
