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
        } else {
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

    onCaffeineTimeTargetChanged: {
        if (caffeineTimer.running) {
            caffeineTimer.almostThere = root.caffeineGetSecondsLeft() <= 60;

            caffeineTimer.restart();
        }
    }

    Timer {
        id: caffeineTimer

        property bool almostThere: true

        interval: almostThere ? 1000 : 30000
        running: root.caffeineEnabled && root.caffeineTimeTarget > 0
        repeat: true

        onRunningChanged: {
            if (running) {
                caffeineTimer.almostThere = root.caffeineGetSecondsLeft() <= 60;
            }
        }

        onTriggered: {
            const secondsLeft = root.caffeineGetSecondsLeft();

            if (secondsLeft === 0) {
                root.caffeineEnabled = false;
                return;
            }

            caffeineTimer.almostThere = secondsLeft <= 60;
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

    onBlockWhatChanged: {
        root.restartCaffeineInhibitor();
    }

    onBlockSleepChanged: Config.write("caffeine-sleep", blockSleep)

    onBlockLidSwitchChanged: Config.write("caffeine-lidswitch", blockLidSwitch)

    Process {
        id: caffineInhibitor
    }

    // ─────────────────────────────────────────────
    // Idle configuration
    // ─────────────────────────────────────────────

    property double idleLockMs: 1000 * 60 * 0.5
    property double idleSleepWhenLockedMs: 1000 * 60 * 5
    property double idleSleepMs: 1000 * 60 * 10
    property double idleDisplayoffWhenLockedMs: 1000 * 60 * 0.3
    property double idleDisplayoffMs: 1000 * 60 * 10

    readonly property double currentIdleDisplayoffMs: Globals.screenLocked ? idleDisplayoffWhenLockedMs : idleDisplayoffMs

    readonly property double currentIdleSleepMs: Globals.screenLocked ? idleSleepWhenLockedMs : idleSleepMs

    onIdleLockMsChanged: {
        Config.write("idle-lock-ms", idleLockMs);
        root.swayidleRefresh();
    }

    onIdleSleepWhenLockedMsChanged: {
        Config.write("idle-sleep-locked-ms", idleSleepWhenLockedMs);
        root.swayidleRefresh();
    }

    onIdleSleepMsChanged: {
        Config.write("idle-sleep-ms", idleSleepMs);
        root.swayidleRefresh();
    }

    onIdleDisplayoffWhenLockedMsChanged: {
        Config.write("idle-displayoff-locked-ms", idleDisplayoffWhenLockedMs);
        root.swayidleRefresh();
    }

    onIdleDisplayoffMsChanged: {
        Config.write("idle-displayoff-ms", idleDisplayoffMs);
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

    // Converts milliseconds to a valid swayidle timeout.
    // A zero or negative value disables that timeout.
    function timeoutSeconds(milliseconds) {
        const ms = Number(milliseconds);

        if (!Number.isFinite(ms) || ms <= 0)
            return 0;

        return Math.max(1, Math.ceil(ms / 1000));
    }

    // Adds a timeout and its optional resume command.
    function appendTimeout(args, milliseconds, command, resumeCommand) {
        const seconds = root.timeoutSeconds(milliseconds);
        if (seconds <= 0)
            return;
        args.push("timeout", String(seconds), command);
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
                root.appendTimeout(args, root.idleLockMs, root.shellCommand(MiscConfig.lockCmd));
            }
            // Turn off displays.
            root.appendTimeout(args, root.currentIdleDisplayoffMs, root.shellCommand(root.monitorOffCmd), root.shellCommand(root.monitorOnCmd));
            // Suspend the computer.
            root.appendTimeout(args, root.currentIdleSleepMs, "systemctl suspend");
        }
        // Lock requests from logind.
        args.push("lock", root.shellCommand(MiscConfig.lockCmd));
        // Make sure displays are on after unlocking.
        args.push("unlock", root.shellCommand(root.monitorOnCmd));
        // Lock before system sleep if not already locked.
        // Run the lock command in the background, then wait
        // three seconds. swayidle -w waits for this shell.
        const beforeSleepCommand = locked ? "true" : root.shellCommand(MiscConfig.lockCmd) + " & sleep 3";

        args.push("before-sleep", beforeSleepCommand);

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
    }

    // ─────────────────────────────────────────────
    // Configuration loading
    // ─────────────────────────────────────────────

    function readDuration(key, fallback) {
        const value = Config.read(key);

        if (value === undefined || value === null)
            return fallback;

        const number = Number(value);

        if (!Number.isFinite(number) || number < 0)
            return fallback;

        return number;
    }

    Component.onCompleted: {
        root.idleLockMs = root.readDuration("idle-lock-ms", root.idleLockMs);

        root.idleSleepWhenLockedMs = root.readDuration("idle-sleep-locked-ms", root.idleSleepWhenLockedMs);

        root.idleSleepMs = root.readDuration("idle-sleep-ms", root.idleSleepMs);

        root.idleDisplayoffWhenLockedMs = root.readDuration("idle-displayoff-locked-ms", root.idleDisplayoffWhenLockedMs);

        root.idleDisplayoffMs = root.readDuration("idle-displayoff-ms", root.idleDisplayoffMs);

        const lid = Config.read("caffeine-lidswitch");
        if (typeof lid === "boolean")
            root.blockLidSwitch = lid;

        const sleep = Config.read("caffeine-sleep");
        if (typeof sleep === "boolean")
            root.blockSleep = sleep;

        root.swayidleRefresh();
    }
}
