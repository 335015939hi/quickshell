pragma Singleton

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

    //suspend hiding all slides. decrement this when mouse leaves slide
    property bool globalSuspendSlideAutohide: false

    //brightness
    property int brightnessValue: -1
    Process {
        id: brightnessGet
        running: true
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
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
                brightnessGet.running = true;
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
}
