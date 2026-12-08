//ScreenRecordService.qml
pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs

Singleton {
    id: root

    // ---------------------------------------------------------
    // Public API
    // ---------------------------------------------------------

    readonly property bool active: gpuRecorder.running

    property alias outputDevices: outputDeviceModel
    property alias audioDevices: audioDeviceModel

    property string outputDirectory: {
        const saved = Config.read("screenrecord-output-dir");

        return saved ? String(saved) : (Quickshell.env("HOME") || "/tmp") + "/Videos";
    }

    onOutputDirectoryChanged: {
        Config.write("screenrecord-output-dir", outputDirectory);
    }

    property int fps: 60

    // Use XDG Desktop Portal to choose the capture output instead
    // of using the enabled entries in outputDevices.
    property bool usePortal: false

    readonly property string outputFile: currentOutputFile
    property string currentOutputFile: ""

    property string lastError: ""

    // ---------------------------------------------------------
    // Device models
    // ---------------------------------------------------------

    ListModel {
        id: outputDeviceModel
    }

    ListModel {
        id: audioDeviceModel

        ListElement {
            name: "default_output"
            enabled: true
        }
    }

    function findDeviceIndex(model, name) {
        for (let i = 0; i < model.count; i++) {
            if (model.get(i).name === name)
                return i;
        }

        return -1;
    }

    // ---------------------------------------------------------
    // Output device discovery
    // ---------------------------------------------------------

    function syncOutputDevices() {
        const screens = Quickshell.screens;

        // Remove disconnected monitors.
        for (let i = outputDeviceModel.count - 1; i >= 0; i--) {
            const name = outputDeviceModel.get(i).name;

            if (!screens.some(screen => screen.name === name))
                outputDeviceModel.remove(i);
        }

        // Add newly connected monitors.
        for (const screen of screens) {
            if (findDeviceIndex(outputDeviceModel, screen.name) < 0) {
                outputDeviceModel.append({
                    name: screen.name,
                    enabled: true
                });
            }
        }
    }

    Connections {
        target: Quickshell

        function onScreensChanged() {
            root.syncOutputDevices();
        }
    }

    // ---------------------------------------------------------
    // Audio device discovery
    // ---------------------------------------------------------

    property bool audioRefreshPending: false

    function parseAudioDevices(text) {
        const devices = [];

        for (const line of text.split(/\r?\n/)) {
            const separator = line.indexOf("|");

            if (separator <= 0)
                continue;

            const name = line.slice(0, separator).trim();

            if (name && !devices.includes(name))
                devices.push(name);
        }

        return devices;
    }

    function syncAudioDevices(names) {
        if (!names.includes("default_output"))
            names.unshift("default_output");

        // Remove unavailable devices.
        for (let i = audioDeviceModel.count - 1; i >= 0; i--) {
            const name = audioDeviceModel.get(i).name;

            if (!names.includes(name))
                audioDeviceModel.remove(i);
        }

        // Preserve existing enabled states.
        for (const name of names) {
            if (findDeviceIndex(audioDeviceModel, name) < 0) {
                audioDeviceModel.append({
                    name: name,
                    enabled: name === "default_output"
                });
            }
        }
    }

    function isHardwareAudioNode(node) {
        return node !== null && node.audio !== null && !node.isStream;
    }

    function refreshAudioDevices() {
        if (!Pipewire.ready)
            return;

        if (audioLister.running) {
            audioRefreshPending = true;
            return;
        }

        audioLister.running = true;
    }

    Connections {
        target: Pipewire

        function onReadyChanged() {
            if (Pipewire.ready)
                root.refreshAudioDevices();
        }
    }

    Connections {
        target: Pipewire.nodes

        function onObjectInsertedPost(object, index) {
            if (root.isHardwareAudioNode(object))
                root.refreshAudioDevices();
        }

        function onObjectRemovedPre(object, index) {
            if (root.isHardwareAudioNode(object))
                root.refreshAudioDevices();
        }
    }

    // ---------------------------------------------------------
    // Monitor capture geometry
    // ---------------------------------------------------------

    function getMonitorInfo() {
        return Quickshell.screens.map(screen => ({
                    name: screen.name,
                    model: screen.model,
                    width: screen.width,
                    height: screen.height,
                    x: screen.x,
                    y: screen.y,
                    scale: screen.devicePixelRatio || 1
                }));
    }

    function buildCaptureSource(monitors) {
        if (!monitors.length)
            return "";

        // Use a common scale to preserve relative geometry.
        let commonScale = 1;

        for (const monitor of monitors) {
            commonScale = Math.max(commonScale, monitor.scale);
        }

        // Normalize the origin, including negative positions.
        let minX = Infinity;
        let minY = Infinity;

        for (const monitor of monitors) {
            minX = Math.min(minX, monitor.x);
            minY = Math.min(minY, monitor.y);
        }

        return monitors.map(monitor => {
            const x = Math.round((monitor.x - minX) * commonScale);

            const y = Math.round((monitor.y - minY) * commonScale);

            const width = Math.round(monitor.width * commonScale);

            const height = Math.round(monitor.height * commonScale);

            return [monitor.name, `x=${x}`, `y=${y}`, `width=${width}`, `height=${height}`].join(";");
        }).join("|");
    }

    // ---------------------------------------------------------
    // Recording
    // ---------------------------------------------------------

    function makeTimestamp() {
        const d = new Date();

        const pad = (n, length) => String(n).padStart(length, "0");

        return (d.getFullYear() + pad(d.getMonth() + 1) + pad(d.getDate()) + "-" + pad(d.getHours()) + pad(d.getMinutes()) + pad(d.getSeconds()) + "-" + pad(d.getMilliseconds(), 3));
    }

    function start() {
        if (gpuRecorder.running)
            return;

        root.lastError = "";

        // -----------------------------------------------------
        // Output directory
        // -----------------------------------------------------

        const rawDirectory = String(root.outputDirectory);

        if (!rawDirectory.trim()) {
            root.lastError = "Output directory cannot be empty";
            console.error(root.lastError);
            return;
        }

        const directory = rawDirectory.replace(/\/+$/, "") || "/";

        // -----------------------------------------------------
        // Capture source
        // -----------------------------------------------------

        let captureSource;

        if (root.usePortal) {
            // Let XDG Desktop Portal display its output-selection UI.
            // outputDevices and their enabled states are ignored.
            captureSource = "portal";
        } else {
            // Use the enabled outputDevices entries.
            syncOutputDevices();

            const selectedOutputNames = [];

            for (let i = 0; i < outputDeviceModel.count; i++) {
                const device = outputDeviceModel.get(i);

                if (device.enabled)
                    selectedOutputNames.push(device.name);
            }

            if (!selectedOutputNames.length) {
                root.lastError = "No output devices selected";
                console.error(root.lastError);
                return;
            }

            const availableMonitors = getMonitorInfo();

            const monitors = availableMonitors.filter(screen => selectedOutputNames.includes(screen.name));

            if (monitors.length !== selectedOutputNames.length) {
                root.lastError = "One or more selected monitors are unavailable";
                console.error(root.lastError);
                return;
            }

            captureSource = buildCaptureSource(monitors);
        }

        // -----------------------------------------------------
        // Selected audio devices
        // -----------------------------------------------------

        const selectedAudioNames = [];

        for (let i = 0; i < audioDeviceModel.count; i++) {
            const device = audioDeviceModel.get(i);

            if (device.enabled)
                selectedAudioNames.push(device.name);
        }

        // -----------------------------------------------------
        // Construct command
        // -----------------------------------------------------

        const args = ["gpu-screen-recorder", "-w", captureSource, "-f", String(root.fps), "-c", "mp4"];

        if (root.usePortal) {
            // Do not reuse the previous portal selection. Show the
            // portal chooser for each new recording.
            args.push("-restore-portal-session", "no");
        }

        // One -a argument for each enabled audio device.
        for (const name of selectedAudioNames)
            args.push("-a", name);

        // Generate output filename inside the selected directory.
        const filename = "Screen Recording-" + makeTimestamp() + ".mp4";

        root.currentOutputFile = directory === "/" ? "/" + filename : directory + "/" + filename;

        args.push("-o", root.currentOutputFile);

        // -----------------------------------------------------
        // Launch
        // -----------------------------------------------------

        gpuRecorder.stopRequested = false;
        gpuRecorder.command = args;
        gpuRecorder.running = true;

        console.log("Starting GPU Screen Recorder:");
        console.log(args.join(" "));
        console.log("Output:", root.currentOutputFile);
    }

    function stop() {
        if (!gpuRecorder.running)
            return;

        gpuRecorder.stopRequested = true;
        gpuRecorder.signal(2);
    }

    // ---------------------------------------------------------
    // GPU Screen Recorder process
    // ---------------------------------------------------------

    Process {
        id: gpuRecorder

        property bool stopRequested: false

        running: false
        command: []

        stderr: StdioCollector {
            id: recorderStderr
        }

        onExited: function (exitCode, exitStatus) {
            if (exitCode !== 0 && !stopRequested) {
                root.lastError = recorderStderr.text.trim() || `GPU Screen Recorder exited with code ${exitCode}`;

                console.error(root.lastError);
            }

            stopRequested = false;
        }
    }

    // ---------------------------------------------------------
    // Audio enumeration process
    // ---------------------------------------------------------

    Process {
        id: audioLister

        command: ["gpu-screen-recorder", "--list-audio-devices"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.syncAudioDevices(root.parseAudioDevices(this.text));
            }
        }

        stderr: StdioCollector {
            id: audioListerStderr
        }

        onExited: function (exitCode, exitStatus) {
            if (exitCode !== 0) {
                console.warn("Audio enumeration failed:", audioListerStderr.text);
            }

            if (root.audioRefreshPending) {
                root.audioRefreshPending = false;
                root.refreshAudioDevices();
            }
        }
    }

    // ---------------------------------------------------------
    // Initialization
    // ---------------------------------------------------------

    Component.onCompleted: {
        syncOutputDevices();

        if (Pipewire.ready)
            refreshAudioDevices();
    }
}
