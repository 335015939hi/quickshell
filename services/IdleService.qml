//IdleService.qml
pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs

Singleton {
    id: root

    // ─────────────────────────────────────────────
    // Caffeine
    // ─────────────────────────────────────────────

    property real caffeineTimeTarget: 0
    property bool caffeineEnabled: false

    property bool blockLidSwitch: true
    property bool blockSleep: true

    readonly property var caffeineAvailableTimes: [300, 1800, 3600, 21600, 86400, -1]

    property int lastTimeIndex: -1

    function caffeineGetSecondsLeft() {
        if (root.caffeineTimeTarget <= 0)
            return -1;

        return Math.max(0, Math.ceil((root.caffeineTimeTarget - Date.now()) / 1000));
    }

    onCaffeineEnabledChanged: {
        if (root.caffeineEnabled) {
            if (root.lastTimeIndex < 0)
                root.lastTimeIndex = 0;

            root.restartCaffeineInhibitor();
            root.scheduleCaffeineExpiry();
        } else {
            caffeineTimer.stop();
            caffineInhibitor.running = false;
            root.lastTimeIndex = -1;
            root.caffeineTimeTarget = 0;
        }

        root.swayidleRefresh();
    }

    onLastTimeIndexChanged: {
        const index = root.lastTimeIndex;

        if (index < 0 || index >= root.caffeineAvailableTimes.length) {
            if (index !== -1) {
                root.lastTimeIndex = -1;
                return;
            }

            root.caffeineTimeTarget = 0;

            if (root.caffeineEnabled)
                root.caffeineEnabled = false;

            return;
        }

        const seconds = Number(root.caffeineAvailableTimes[index]);

        if (!Number.isFinite(seconds) || seconds < -1) {
            root.lastTimeIndex = -1;
            return;
        }

        root.caffeineTimeTarget = seconds < 0 ? 0 : Date.now() + seconds * 1000;

        if (!root.caffeineEnabled)
            root.caffeineEnabled = true;
    }

    function scheduleCaffeineExpiry() {
        if (!root.caffeineEnabled || root.caffeineTimeTarget <= 0) {
            caffeineTimer.stop();
            return;
        }

        const remaining = root.caffeineTimeTarget - Date.now();

        if (remaining <= 0) {
            root.caffeineEnabled = false;
            return;
        }

        caffeineTimer.interval = Math.ceil(remaining);
        caffeineTimer.restart();
    }

    onCaffeineTimeTargetChanged: {
        root.scheduleCaffeineExpiry();
    }

    Timer {
        id: caffeineTimer

        repeat: false

        onTriggered: {
            // Recheck the deadline in case the system clock changed.
            root.scheduleCaffeineExpiry();
        }
    }

    // ─────────────────────────────────────────────
    // Systemd inhibitor
    // ─────────────────────────────────────────────

    readonly property string blockWhat: {
        let result = "--what=idle";

        if (root.blockSleep)
            result += ":sleep";

        if (root.blockLidSwitch)
            result += ":handle-lid-switch";

        return result;
    }

    function buildCaffeineInhibitorCommand() {
        return ["systemd-inhibit", root.blockWhat, "--who=Quickshell", "--why=Caffeine mode enabled", "--mode=block", "sleep", "infinity"];
    }

    function restartCaffeineInhibitor() {
        if (!root.caffeineEnabled)
            return;

        caffineInhibitor.exec(root.buildCaffeineInhibitorCommand());
    }

    onBlockWhatChanged: root.restartCaffeineInhibitor()
    onBlockSleepChanged: Config.write("caffeine-sleep", blockSleep)
    onBlockLidSwitchChanged: Config.write("caffeine-lidswitch", blockLidSwitch)

    Process {
        id: caffineInhibitor
    }

    // ─────────────────────────────────────────────
    // Idle configuration
    // ─────────────────────────────────────────────

    property int idleLockS: 60 * 10
    property int idleSleepWhenLockedS: 60 * 15.5
    property int idleSleepS: 60 * 30
    property int idleDisplayoffWhenLockedS: 60 * 15
    property int idleDisplayoffS: 60 * 10.5
    property bool lockWhenSleep: true

    readonly property int currentIdleDisplayoffS: Globals.screenLocked ? idleDisplayoffWhenLockedS : idleDisplayoffS
    readonly property int currentIdleSleepS: Globals.screenLocked ? idleSleepWhenLockedS : idleSleepS

    onLockWhenSleepChanged: {
        Config.write("idle-lock-when-sleep", lockWhenSleep);
        root.swayidleRefresh();
    }
    onIdleLockSChanged: {
        Config.write("idle-lock-s", idleLockS);
        root.swayidleRefresh();
    }
    onIdleSleepWhenLockedSChanged: {
        Config.write("idle-sleep-locked-s", idleSleepWhenLockedS);
        root.swayidleRefresh();
    }
    onIdleSleepSChanged: {
        Config.write("idle-sleep-s", idleSleepS);
        root.swayidleRefresh();
    }
    onIdleDisplayoffWhenLockedSChanged: {
        Config.write("idle-displayoff-locked-s", idleDisplayoffWhenLockedS);
        root.swayidleRefresh();
    }
    onIdleDisplayoffSChanged: {
        Config.write("idle-displayoff-s", idleDisplayoffS);
        root.swayidleRefresh();
    }

    // ─────────────────────────────────────────────
    // Commands
    // ─────────────────────────────────────────────

    readonly property string monitorOffCmd: "hyprctl dispatch 'hl.dsp.dpms({ action = \"disable\" })'"
    readonly property string monitorOnCmd: "hyprctl dispatch 'hl.dsp.dpms({ action = \"enable\" })'"

    // POSIX shell argument quoting.
    // Protects the outer shell command from injected syntax.
    function shellQuote(value) {
        return "'" + String(value ?? "").replace(/'/g, "'\\''") + "'";
    }
    // Executes a shell script as one safely quoted argument.
    function shellCommand(script) {
        return "sh -c " + root.shellQuote(script);
    }

    // Adds a timeout expressed directly in seconds and its optional resume command.
    // A zero or negative value disables that timeout.
    function appendTimeout(args, seconds, command, resumeCommand) {
        const timeout = Math.trunc(Number(seconds));
        if (!Number.isFinite(timeout) || timeout <= 0)
            return;
        args.push("timeout", String(timeout), command);
        if (resumeCommand !== undefined && resumeCommand !== null) {
            args.push("resume", resumeCommand);
        }
    }

    // ─────────────────────────────────────────────
    // swayidle configuration generation
    // ─────────────────────────────────────────────
    function buildSwayidleCommand() {
        const args = ["swayidle", "-w"];
        const locked = Globals.screenLocked;
        // Caffeine disables all automatic idle actions.
        if (!root.caffeineEnabled) {
            // Don't repeatedly execute the lock command
            // while the session is already locked.
            if (!locked) {
                root.appendTimeout(args, root.idleLockS, root.shellCommand(MiscConfig.lockCmd));
            }
            // Turn off displays.
            root.appendTimeout(args, root.currentIdleDisplayoffS, root.shellCommand(root.monitorOffCmd), root.shellCommand(root.monitorOnCmd));
            // Suspend the computer.
            root.appendTimeout(args, root.currentIdleSleepS, root.shellCommand(MiscConfig.sleepCmd));
        }
        if (lockWhenSleep) {
            // Lock requests from logind.
            args.push("lock", root.shellCommand(MiscConfig.lockCmd));
            // Make sure displays are on after unlocking.
            args.push("unlock", root.shellCommand(root.monitorOnCmd));
            // Lock before system sleep if not already locked.
            // Run the lock command in the background, then wait
            // three seconds. swayidle -w waits for this shell.
            const beforeSleepCommand = locked ? "true" : root.shellCommand(MiscConfig.lockCmd) + " & sleep 3";
            args.push("before-sleep", beforeSleepCommand);
        }

        // Restore displays after waking from suspend.
        args.push("after-resume", root.shellCommand(root.monitorOnCmd));

        return args;
    }

    // ─────────────────────────────────────────────
    // swayidle process management
    // ─────────────────────────────────────────────

    function swayidleRefresh() {
        swayidleRefreshTimer.restart();
    }

    Timer {
        id: swayidleRefreshTimer

        interval: 250
        repeat: false

        onTriggered: {
            console.log(root.buildSwayidleCommand());
            swayidle.exec(root.buildSwayidleCommand());
        }
    }

    Process {
        id: swayidle
    }

    // Refresh when the lock state changes.
    Connections {
        target: Globals

        function onScreenLockedChanged() {
            root.swayidleRefresh();
        }
    }

    // Refresh when the configured lock command changes.
    Connections {
        target: MiscConfig

        function onLockCmdChanged() {
            root.swayidleRefresh();
        }

        function onSleepCmdChanged() {
            root.swayidleRefresh();
        }
    }

    // ─────────────────────────────────────────────
    // Configuration loading
    // ─────────────────────────────────────────────

    function readDuration(key, fallback) {
        let value = Config.read(key);

        if (value === undefined || value === null)
            return fallback;

        const number = Number(value);

        if (!Number.isFinite(number) || number < 0)
            return fallback;

        return Math.trunc(number);
    }

    Component.onCompleted: {
        root.idleLockS = root.readDuration("idle-lock-s", root.idleLockS);
        root.idleSleepWhenLockedS = root.readDuration("idle-sleep-locked-s", root.idleSleepWhenLockedS);
        root.idleSleepS = root.readDuration("idle-sleep-s", root.idleSleepS);
        root.idleDisplayoffWhenLockedS = root.readDuration("idle-displayoff-locked-s", root.idleDisplayoffWhenLockedS);
        root.idleDisplayoffS = root.readDuration("idle-displayoff-s", root.idleDisplayoffS);

        let x;
        x = Config.read("caffeine-lidswitch");
        if (typeof x === "boolean")
            root.blockLidSwitch = x;

        x = Config.read("caffeine-sleep");
        if (typeof x === "boolean")
            root.blockSleep = x;

        x = Config.read("idle-lock-when-sleep");
        lockWhenSleep = x === undefined ? lockWhenSleep : x;

        root.swayidleRefresh();
    }
}
