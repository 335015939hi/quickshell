// CPUService.qml
pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs

Singleton {
    id: root
    // CPU polling
    property int polling: 0
    property bool backgroundPolling: false
    onBackgroundPollingChanged: {
        Config.write("cpu-background-polling", backgroundPolling);
    }

    property var usage: new Uint16Array(Globals.sysmonRememberUnits) // per-10000 usage
    property var usagePerCore: []
    property int coreCount: 0

    signal enabled
    signal disabled
    signal update

    function clearState() {
        root.coreCount = 0;
        root.usagePerCore = [];
        root.usage = new Uint16Array(Globals.sysmonRememberUnits);
    }

    function pushUsage(usagePer10000: int) {
        root.usage.copyWithin(1, 0);
        root.usage[0] = usagePer10000;
    }
    function pushUsagePerCore(usagePer10000: int, coreIndex: int) {
        while (root.usagePerCore.length < coreIndex + 1) {
            root.usagePerCore.push(new Uint16Array(Globals.sysmonRememberUnits));
            root.coreCount++;
        }
        root.usagePerCore[coreIndex].copyWithin(1, 0);
        root.usagePerCore[coreIndex][0] = usagePer10000;
    }

    // Parse a complete /proc/stat snapshot.
    function processStat(data: string) {
        const lines = data.split("\n");
        for (const line of lines) {
            const fields = line.trim().split(/\s+/);
            if (fields.length < 9)
                continue;
            const label = fields[0];
            const isAggregate = label === "cpu";
            let core = -1;
            if (!isAggregate) {
                if (!label.startsWith("cpu"))
                    continue;
                core = Number(label.slice(3));

                if (!Number.isInteger(core) || core < 0)
                    continue;
            }

            // user, nice, system, idle, iowait, irq, softirq, steal
            // Guest and guest_nice are already included in user and nice.
            let total = 0;

            for (let i = 1; i <= 8; i++)
                total += Number(fields[i]);

            const idle = Number(fields[4]) + Number(fields[5]);
            const previous = isAggregate ? null : statFile.previousCoreStats[core];
            const previousIdle = isAggregate ? statFile.previousIdle : previous ? previous.idle : 0;
            const previousTotal = isAggregate ? statFile.previousTotal : previous ? previous.total : 0;

            let usage = 0;

            if (previousTotal > 0 && total > previousTotal) {
                const deltaTotal = total - previousTotal;
                const deltaIdle = idle - previousIdle;
                usage = Math.round(10000 * (1 - deltaIdle / deltaTotal));
                usage = Math.max(0, Math.min(10000, usage));
            }

            if (isAggregate) {
                root.pushUsage(usage);
                statFile.previousIdle = idle;
                statFile.previousTotal = total;
            } else {
                statFile.previousCoreStats[core] = {
                    idle,
                    total
                };

                root.pushUsagePerCore(usage, core);
            }
        }

        root.update();
    }

    Connections {
        target: Globals
        function onSysmonRememberUnitsChanged() {
            root.clearState();
        }
    }

    // /proc/stat reader
    FileView {
        id: statFile

        path: pollTimer.running ? "/proc/stat" : ""

        property double previousIdle: 0
        property double previousTotal: 0
        property var previousCoreStats: ({})

        onLoaded: {
            root.processStat(statFile.text());
        }
    }

    Timer {
        id: pollTimer

        interval: Globals.pollIntervalMs
        repeat: true
        running: root.backgroundPolling || root.polling > 0

        onTriggered: {
            statFile.reload();
        }

        onRunningChanged: {
            if (running) {
                root.clearState();
            } else {
                // Unload variables to free memory.
                root.coreCount = 0;
                root.usagePerCore = root.usage = null;
            }
        }
    }

    Component.onCompleted: {
        const x = Config.read("cpu-background-polling");
        root.backgroundPolling = x === undefined ? false : x;
    }
}
