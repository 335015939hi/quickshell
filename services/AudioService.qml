pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // The default sink can be null briefly while PipeWire changes devices,
    // or permanently when the system has no output device.
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: root.sink ? root.sink.audio : null

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    // Expose live state as read-only properties. Writes go through the
    // setters below so they reach PipeWire instead of shadowing a binding.
    readonly property bool muted: root.audio ? root.audio.muted : false
    readonly property real volume: root.audio ? root.audio.volume : 0

    function setMuted(value: bool): void {
        if (root.audio)
            root.audio.muted = value;
    }

    function setVolume(value: real): void {
        if (root.audio && Number.isFinite(value))
            root.audio.volume = Math.max(0, value);
    }
}
