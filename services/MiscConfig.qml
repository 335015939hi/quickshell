//MiscConfig.qml
pragma Singleton

import Quickshell
import QtQuick
import qs

Singleton {
    id: root

    //session command config
    property string sleepCmd: "systemctl suspend"
    property string lockCmd: "qs ipc call lockScreen lock"
    property string rebootCmd: "systemctl reboot"
    property string shutdownCmd: "systemctl poweroff"
    property string logoutCmd: "hyprshutdown"

    //system stats polling
    property bool systemBackgroundPoll: true
    property int pollIntervalMs: 500
    property int sysmonRememberUnits: 300

    onSleepCmdChanged: Config.write("sleep-command", sleepCmd)
    onLockCmdChanged: Config.write("lock-command", lockCmd)
    onRebootCmdChanged: Config.write("reboot-command", rebootCmd)
    onShutdownCmdChanged: Config.write("shutdown-command", shutdownCmd)
    onLogoutCmdChanged: Config.write("logout-command", logoutCmd)
    onSystemBackgroundPollChanged: Config.write("system-stats-background-poll", systemBackgroundPoll)
    onPollIntervalMsChanged: Config.write("system-stats-background-poll-interval", pollIntervalMs)
    onSysmonRememberUnitsChanged: Config.write("system-stats-background-poll-remember-count", sysmonRememberUnits)

    Component.onCompleted: {
        let x;
        x = Config.read("sleep-command");
        sleepCmd = x === undefined ? sleepCmd : x;
        x = Config.read("lock-command");
        lockCmd = x === undefined ? lockCmd : x;
        x = Config.read("reboot-command");
        rebootCmd = x === undefined ? rebootCmd : x;
        x = Config.read("shutdown-command");
        shutdownCmd = x === undefined ? shutdownCmd : x;
        x = Config.read("logout-command");
        logoutCmd = x === undefined ? logoutCmd : x;
        x = Config.read("system-stats-background-poll");
        systemBackgroundPoll = x === undefined ? systemBackgroundPoll : x;
        x = Config.read("system-stats-background-poll-interval");
        if (Number.isSafeInteger(x) && x >= 1 && x <= 60000)
            pollIntervalMs = x;

        x = Config.read("system-stats-background-poll-remember-count");
        if (Number.isSafeInteger(x) && x >= 1 && x <= 100000)
            sysmonRememberUnits = x;
    }
}
