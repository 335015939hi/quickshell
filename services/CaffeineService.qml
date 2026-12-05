//CaffeineService.qml
pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io

Singleton {
    id: root
    property real timeTarget: 0
    property bool enabled: false

    property bool blockLidSwitch: true
    property bool blockIdle: true
    property bool blockSleep: true

    property var availableTimes: [300, 1800, 3600, 21600, -1]
    property var lastTimeIndex: -1

    function onEnabledChanged() {
        if (CaffeineService.enabled) {
            if (CaffeineService.lastTimeIndex < 0) {
                CaffeineService.lastTimeIndex = 0;
            }
        } else {
            CaffeineService.lastTimeIndex = -1;
        }
    }

    function getSecondsLeft() {
        if (root.timeTarget == 0) {
            return -1;
        }
        let t = root.timeTarget - Date.now();
        if (t < 0)
            t = 0;
        return Math.floor(t / 1000);
    }

    Process {
        id: caffineSleepInhibitor
        command: ["systemd-inhibit", "--what=sleep", "--who=Quickshell", "--why=Caffeine mode enabled", "--mode=block", "sleep", "infinity"]
        running: root.enabled && root.blockSleep
    }
    Process {
        id: caffineIdleInhibitor
        command: ["systemd-inhibit", "--what=idle", "--who=Quickshell", "--why=Caffeine mode enabled", "--mode=block", "sleep", "infinity"]
        running: root.enabled && root.blockIdle
    }
    Process {
        id: caffineLidInhibitor
        command: ["systemd-inhibit", "--what=handle-lid-switch", "--who=Quickshell", "--why=Caffeine mode enabled", "--mode=block", "sleep", "infinity"]
        running: root.enabled && root.blockLidSwitch
    }
    Timer {
        id: caffeineTimer
        interval: caffeineTimer.almostThere ? 1000 : 30000
        property bool almostThere: true
        running: root.enabled && root.timeTarget > 0
        repeat: true
        onTriggered: {
            let s = root.getSecondsLeft();
            if (s == 0) {
                console.log("caffeine expiring");
                root.enabled = false;
                return;
            }
            console.log("caffeine:" + s + "seconds left");
            caffeineTimer.almostThere = root.getSecondsLeft() < 60;
        }
        onRunningChanged: {
            if (running) {
                caffeineTimer.almostThere = root.getSecondsLeft() < 60;
            }
        }
    }
    onTimeTargetChanged: {
        if (caffeineTimer.running) {
            caffeineTimer.restart();
        }
    }
}
