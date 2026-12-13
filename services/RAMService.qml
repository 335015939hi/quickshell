// RAMService.qml
pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs
import qs.services

Singleton {
    id: root

    property int polling: 0

    property var usage: null
    property double avail: 0
    property double max: 0

    signal update

    function clearState() {
        if (!pollTimer.running)
            return;
        avail = max = 0;
        usage = new Uint32Array(MiscConfig.sysmonRememberUnits);
    }

    Connections {
        target: MiscConfig
        function onSysmonRememberUnitsChanged() {
            root.clearState();
        }
    }

    FileView {
        id: statFile
        path: pollTimer.running ? "/proc/meminfo" : ""
        onLoaded: {
            // A reload may finish after polling was disabled and usage was
            // released. Ignore that stale completion instead of dereferencing null.
            if (!pollTimer.running || !root.usage)
                return;

            let text = statFile.text();
            const total = text.match(/^MemTotal:\s+(\d+)/m);
            const available = text.match(/^MemAvailable:\s+(\d+)/m);

            if (!total || !available)
                return;
            root.max = Number(total[1]);
            root.avail = Number(available[1]);

            root.usage.copyWithin(1, 0);
            root.usage[0] = max - avail;

            root.update();
        }
    }

    Timer {
        id: pollTimer
        interval: MiscConfig.pollIntervalMs
        repeat: true
        running: MiscConfig.systemBackgroundPoll || root.polling > 0

        onTriggered: statFile.reload()
        onRunningChanged: {
            if (running) {
                root.clearState();
            } else {
                root.usage = null;
            }
        }
    }
}
