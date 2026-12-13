pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root
    //battery stuff
    readonly property var dev: UPower.displayDevice
    readonly property real percentage: dev.percentage
    readonly property bool present: dev && dev.ready && dev.isPresent && dev.type === UPowerDeviceType.Battery
    // `dev.percentage` is a 0.0–1.0 fraction (energy / energyCapacity),
    // not a 0–100 number — scale it once so all thresholds and the
    // displayed integer below read naturally.
    readonly property bool charging: present && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged)

    readonly property string icon: {
        const percent = Math.max(0, Math.min(100, Math.floor(root.dev.percentage * 10) * 10));
        const icon = "battery-" + String(percent).padStart(3, "0");
        return icon + (root.charging ? "-charging" : "") + "-symbolic.svg";
    }
    readonly property string _batteryText: Math.floor(percentage * 100)
    readonly property string batteryText: _batteryText + "%"
    readonly property string batteryTextWithCharging: _batteryText + (root.charging ? "% (Charging)" : (UPowerDeviceState.FullyCharged ? "% (Full)" : "%"))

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
