//CaffeineService.qml
pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs

Singleton {
    id: root
    property real timeTarget: 0
    property bool caffeineEnabled: false
    property alias enabled: root.caffeineEnabled

    property bool blockLidSwitch: true
    onBlockLidSwitchChanged: {
        Config.write("caffeine-lidswitch", blockLidSwitch);
    }

    property bool blockSleep: true
    onBlockSleepChanged: {
        Config.write("caffeine-sleep", blockSleep);
    }

    property var availableTimes: [300, 1800, 3600, 21600, 86400, -1]
    property var lastTimeIndex: -1

    onEnabledChanged: {
        if (root.enabled) {
            if (root.lastTimeIndex < 0) {
                root.lastTimeIndex = 0;
            }
            caffineInhibitor.running = true;
        } else {
            root.lastTimeIndex = -1;
            caffineInhibitor.running = false;
        }
    }

    onLastTimeIndexChanged: {
        let index = root.lastTimeIndex;
        if (index < 0) {
            CaffeineService.enabled = false;
            return;
        }
        let time = root.availableTimes[index];
        if (!root.enabled)
            root.enabled = true;
        if (time < 0) {
            time = null;
        } else {
            time = Date.now() + (time * 1000);
        }
        root.timeTarget = time;
        //text.refresh();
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

    readonly property string blockWhat: {
        let r = "--what=idle";
        if (root.blockSleep)
            r += ":sleep";
        if (root.blockLidSwitch)
            r += ":handle-lid-switch";
        return r;
    }
    onBlockWhatChanged: {
        if (caffineInhibitor.running) {
            caffineInhibitor.running = false;
            caffineInhibitor.running = true;
        }
    }
    Process {
        id: caffineInhibitor
        command: ["systemd-inhibit", root.blockWhat, "--who=Quickshell", "--why=Caffeine mode enabled", "--mode=block", "sleep", "infinity"]
        running: false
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

    Component.onCompleted: {
        let x = Config.read("caffeine-lidswitch");
        if (x === undefined) {
            root.blockLidSwitch = true;
        } else {
            root.blockLidSwitch = x;
        }
        x = Config.read("caffeine-sleep");
        if (x === undefined) {
            root.blockSleep = true;
        } else {
            root.blockSleep = x;
        }
    }
}
