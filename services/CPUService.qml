pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs

Singleton {
    id: root
    //CPU polling
    property int polling: 0
    property var usage: new Uint16Array(Globals.sysmonRememberUnits)//per-10000 usage
    property var usagePerCore: []

    signal enabled
    signal disabled
    signal update

    function clearState() {
        root.usagePerCore = [];
        root.usage = new Uint16Array(Globals.sysmonRememberUnits);
    }

    function pushUsage(usagePer10000: int) {
        root.usage.copyWithin(1, 0);
        root.usage[0] = usagePer10000;
    }
    function pushUsagePerCore(usagePer10000: int, coreIndex: int) {
        while (root.usagePerCore.length < (coreIndex + 1)) {
            root.usagePerCore.push(new Uint16Array(Globals.sysmonRememberUnits));
        }
        root.usagePerCore[coreIndex].copyWithin(1, 0);
        root.usagePerCore[coreIndex][0] = usagePer10000;
    }

    Connections {
        target: Globals
        function onSysmonRememberUnitsChanged() {
            root.clearState();
        }
    }

    Process {
        id: cpuPoll
        command: ["cat", "/proc/stat"]
        running: true
        property double previousIdle: 0
        property double previousTotal: 0
        property var previousCoreStats: ({})

        onExited: {
            root.update();
        }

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

                let cpuUsage = 0;

                if (previous && total > previous.total) {
                    const deltaTotal = total - previous.total;
                    const deltaIdle = idle - previous.idle;

                    cpuUsage = 10000 * (1 - deltaIdle / deltaTotal);
                }

                if (isAggregate) {
                    root.pushUsage(cpuUsage);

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
                    root.pushUsagePerCore(cpuUsage, core);
                }
            }
        }
    }
    Timer {
        interval: Globals.pollIntervalMs
        repeat: true
        running: root.polling > 0
        onTriggered: {
            cpuPoll.running = true;
        }
    }
}
