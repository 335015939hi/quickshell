//CaffeineService.qml
pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs

Singleton {
    id: root
    property real caffeineTimeTarget: 0
    property bool caffeineEnabled: false

    property bool blockLidSwitch: true
    property bool blockSleep: true

    onBlockSleepChanged: Config.write("caffeine-sleep", blockSleep)
    onBlockLidSwitchChanged: Config.write("caffeine-lidswitch", blockLidSwitch)

    property var caffeineAvailableTimes: [300, 1800, 3600, 21600, 86400, -1]
    property var lastTimeIndex: -1

    onCaffeineEnabledChanged: {
        if (root.caffeineEnabled) {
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
            root.caffeineEnabled = false;
            return;
        }
        let time = root.caffeineAvailableTimes[index];
        if (!root.caffeineEnabled)
            root.caffeineEnabled = true;
        if (time < 0) {
            time = null;
        } else {
            time = Date.now() + (time * 1000);
        }
        root.caffeineTimeTarget = time;
    }

    function caffeineGetSecondsLeft() {
        if (root.caffeineTimeTarget == 0) {
            return -1;
        }
        let t = root.caffeineTimeTarget - Date.now();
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
        running: root.caffeineEnabled && root.caffeineTimeTarget > 0
        repeat: true
        onTriggered: {
            let s = root.caffeineGetSecondsLeft();
            if (s == 0) {
                root.caffeineEnabled = false;
                return;
            }
            caffeineTimer.almostThere = root.caffeineGetSecondsLeft() < 60;
        }
        onRunningChanged: {
            if (running) {
                caffeineTimer.almostThere = root.caffeineGetSecondsLeft() < 60;
            }
        }
    }
    onCaffeineTimeTargetChanged: {
        if (caffeineTimer.running) {
            caffeineTimer.restart();
        }
    }

    Component.onCompleted: {
        let x;
        x = Config.read("caffeine-lidswitch");
        root.blockLidSwitch = x === undefined ? root.blockLidSwitch : x;
        x = Config.read("caffeine-sleep");
        root.blockSleep = x === undefined ? root.blockSleep : x;
    }
}
