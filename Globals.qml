pragma Singleton

import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io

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
    property bool sysmonAllGraphsToggle: true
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
            applyThemeProc.running = true;
        }
    }
    onDarkModeChanged: {
        const scheme = root.darkMode ? "prefer-dark" : "prefer-light";
        darkModeProcSet.exec(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", scheme]);
    }
    onWallpaperChanged: applyThemeProc.running = true
    Process {
        id: applyThemeProc
        command: ["applytheme.sh", wallpaper]
        running: false
    }

    //suspend hiding all slides. decrement this when mouse leaves slide
    property bool globalSuspendSlideAutohide: false
    property int suspendBrightnessChangePopup: 0
    property int suspendAudioChangePopup: 0
    property int suspendNotificationPopup: 0

    //brightness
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
            brightnessSet.newBrightness = v;
            brightnessSet.running = true;
        }
    }
    //reset the brightness to previous value when changing power profiles
    property bool brightnessResetOnProfileChange: true

    //audio
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }
    readonly property var audio: Pipewire.defaultAudioSink.audio
    property bool audioMuted: audio.muted
    property real audioVolume: audio.volume

    readonly property string networkIcon: {
        const devices = Networking.devices.values;

        const wired = devices.find(d => d.type === DeviceType.Wired && d.connected);

        if (wired)
            return "network-wired-activated-symbolic";

        const wifi = devices.find(d => d.type === DeviceType.Wifi && d.connected);

        if (wifi) {
            const network = wifi.networks.values.find(n => n.connected);
            return getWifiSignalIcon(network ? network.signalStrength : 1);
        }

        return "network-wireless-disconnected-symbolic";
    }
    function getWifiSignalIcon(strength) {
        if (strength >= 0.80)
            return "network-wireless-connected-100-symbolic";
        if (strength >= 0.60)
            return "network-wireless-connected-75-symbolic";
        if (strength >= 0.40)
            return "network-wireless-connected-50-symbolic";
        if (strength >= 0.20)
            return "network-wireless-connected-25-symbolic";
        return "network-wireless-connected-00-symbolic";
    }

    readonly property string networkName: {
        const device = Networking.devices.values.find(d => d.connected);
        if (!device)
            return "Disconnected";
        if (device.type === DeviceType.Wifi) {
            const network = device.networks.values.find(n => n.connected);
            if (network)
                return network.name;
        }
        return device.name;
    }

    readonly property var activeNetworkDevice: Networking.devices.values.find(d => d.connected) ?? null

    property var ipv4: null
    property var ipv6: null
    property bool ipRefreshPending: false

    function ipRefreshAddress() {
        // Queue another refresh if one is already running.
        if (ipAddressProc.running) {
            ipRefreshPending = true;
            return;
        }
        if (!activeNetworkDevice) {
            ipv4 = null;
            ipv6 = null;
            return;
        }
        ipRefreshPending = false;
        ipAddressProc.command = ["ip", "-o", "addr", "show", "scope", "global", "dev", activeNetworkDevice.name];
        ipAddressProc.running = true;
    }

    // Refresh whenever the active device changes.
    onActiveNetworkDeviceChanged: ipRefreshAddress()

    // Fetch both IPv4 and IPv6 addresses.
    Process {
        id: ipAddressProc

        command: []

        stdout: StdioCollector {
            onStreamFinished: {
                const ipv4Match = text.match(/\binet\s+([^/\s]+)/);
                const ipv6Match = text.match(/\binet6\s+([^/\s]+)/);
                root.ipv4 = ipv4Match ? ipv4Match[1] : null;
                root.ipv6 = ipv6Match ? ipv6Match[1] : null;
            }
        }
        onExited: {
            if (root.ipRefreshPending) {
                root.ipRefreshPending = false;
                root.ipRefreshAddress();
            }
        }
    }

    // Listen for address changes.
    Process {
        id: ipAddressMonitor

        command: ["ip", "monitor", "address"]
        running: true

        // Take the initial snapshot after the monitor process starts.
        onStarted: root.ipRefreshAddress()

        stdout: SplitParser {
            onRead: data => root.ipRefreshAddress()
        }
    }

    //notifications
    property alias notifications: notificationServer

    NotificationServer {
        id: notificationServer
        actionsSupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        imageSupported: true
        inlineReplySupported: true
        keepOnReload: false
        persistenceSupported: false
        onNotification: notification => {
            notification.tracked = true;
            console.log(notification.appName, notification.summary, notification.body);
        }
    }

    //system stats polling
    property int pollIntervalMs: 500

    //CPU polling
    property int cpuPolling: 0
    property double cpuUsagePercent: 0
    property var cpuUsagePercentPerCore: []
    Process {
        id: cpuPoll
        command: ["cat", "/proc/stat"]
        running: true
        property int previousIdle: 0
        property int previousTotal: 0
        property var previousCoreStats: ({})

        stdout: SplitParser {
            onRead: data => {
                const fields = data.trim().split(/\s+/);
                const label = fields.shift();

                const isAggregate = label === "cpu";
                const match = /^cpu(\d+)$/.exec(label);

                if (!isAggregate && !match)
                    return;

                const values = fields.map(Number);

                // Ignore guest and guest_nice, which are already
                // included in user and nice respectively.
                const idle = values[3] + values[4];
                const total = values.slice(0, 8).reduce((a, b) => a + b, 0);

                let previous;

                if (isAggregate) {
                    previous = {
                        idle: cpuPoll.previousIdle,
                        total: cpuPoll.previousTotal
                    };
                } else {
                    const core = Number(match[1]);
                    previous = cpuPoll.previousCoreStats[core];
                }

                let usage = 0;

                if (previous && total > previous.total) {
                    const deltaTotal = total - previous.total;
                    const deltaIdle = idle - previous.idle;

                    usage = Math.max(0, Math.min(100, 100 * (1 - deltaIdle / deltaTotal)));
                }

                if (isAggregate) {
                    root.cpuUsagePercent = usage;

                    cpuPoll.previousIdle = idle;
                    cpuPoll.previousTotal = total;
                } else {
                    const core = Number(match[1]);

                    // Update previous counters
                    const stats = Object.assign({}, cpuPoll.previousCoreStats);
                    stats[core] = {
                        idle,
                        total
                    };
                    cpuPoll.previousCoreStats = stats;

                    // Update usage array
                    const usages = root.cpuUsagePercentPerCore.slice();
                    usages[core] = usage;
                    root.cpuUsagePercentPerCore = usages;
                }
            }
        }
    }
    Timer {
        interval: root.pollIntervalMs
        repeat: true
        running: root.cpuPolling > 0
        onTriggered: {
            cpuPoll.running = true;
        }
    }

    //RAM polling
    property int memoryPolling: 0
    property double memoryUsageGiB: memoryMaxGiB - memoryAvailGiB
    property double memoryAvailGiB: memoryPoll.availKiB / 1024 / 1024
    property double memoryMaxGiB: memoryPoll.totalKiB / 1024 / 1024
    Process {
        id: memoryPoll

        command: ["cat", "/proc/meminfo"]
        running: true
        property int totalKiB: 0
        property int availKiB: 0

        stdout: StdioCollector {
            id: output

            onStreamFinished: {
                const total = output.text.match(/^MemTotal:\s+(\d+)/m);
                const available = output.text.match(/^MemAvailable:\s+(\d+)/m);

                if (!total || !available)
                    return;
                memoryPoll.totalKiB = Number(total[1]);
                memoryPoll.availKiB = Number(available[1]);
            }
        }
    }

    Timer {
        interval: root.pollIntervalMs
        repeat: true
        running: root.memoryPolling > 0

        onTriggered: {
            if (!memoryPoll.running)
                memoryPoll.running = true;
        }
    }

    //machine specific code
    //system76 charging thresholds
    property int chargeThresholdStart
    property int chargeThresholdEnd
    Process {
        id: system76ChargeThresholdReader
        command: ["system76-power", "charge-thresholds"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const output = this.text;
                const start = output.match(/^Start:\s*(\d+)/m);
                const end = output.match(/^End:\s*(\d+)/m);
                if (start && end) {
                    root.chargeThresholdStart = Number(start[1]);
                    root.chargeThresholdEnd = Number(end[1]);
                } else {
                    console.warn("Failed to parse charging thresholds:", output);
                }
            }
        }
        onExited: (code, status) => {
            if (code !== 0)
                console.warn("Failed to read charging thresholds");
        }
    }
    Process {
        id: system76ChargeThresholdSetter
        property int newStart
        property int newEnd
        command: ["system76-power", "charge-thresholds", newStart + "", newEnd + ""]
        running: false
        onExited: {
            system76ChargeThresholdReader.running = true;
        }
    }
    IpcHandler {
        target: "charge-thresholds"
        function set(start: int, end: int) {
            system76ChargeThresholdSetter.newStart = start;
            system76ChargeThresholdSetter.newEnd = end;
            system76ChargeThresholdSetter.running = true;
        }
    }
}
