pragma Singleton

import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io

Singleton {
    id: root

    property date currentTime: new Date()

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true

        onTriggered: currentTime = new Date()
    }

    //some global UI constants
    property int animationTime: {
        let x = Config.read("animation-time");
        if (x == undefined)
            return 250;
        return x;
    }
    property int spacing: {
        let x = Config.read("spacing");
        if (x == undefined)
            return 8;
        return x;
    }

    property bool sysmonAllGraphsToggle: true
    property string wallpaper: ""
    property bool darkMode: true
    Process {
        id: darkModeProcGet
        command: ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const value = this.text.trim().replace(/^['"]|['"]$/g, "");
                if (value === "prefer-dark")
                    root.darkMode = true;
                else if (value === "prefer-light")
                    root.darkMode = false;
            }
        }
    }
    Process {
        id: darkModeProcSet
        running: false
        onExited: {
            Quickshell.execDetached(["applytheme.sh", root.wallpaper]);
        }
    }
    onDarkModeChanged: {
        const scheme = root.darkMode ? "prefer-dark" : "prefer-light";
        darkModeProcSet.exec(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", scheme]);
    }
    onWallpaperChanged: {
        console.log(root.wallpaper);
        Quickshell.execDetached(["applytheme.sh", root.wallpaper]);
    }

    //suspend hiding all slides. decrement this when mouse leaves slide
    property bool globalSuspendSlideAutohide: false
    property int suspendBrightnessChangePopup: 0
    property int suspendAudioChangePopup: 0
    property int suspendNotificationPopup: 0

    //reset the brightness to previous value when changing power profiles
    property bool brightnessResetOnProfileChange: true

    //notifications
    property alias notifications: notificationServer

    NotificationServer {
        id: notificationServer
        actionsSupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        imageSupported: true
        inlineReplySupported: true
        keepOnReload: false
        persistenceSupported: false
        onNotification: notification => {
            notification.tracked = true;
            console.log(notification.appName, notification.summary, notification.body);
        }
    }

    //system stats polling
    property int pollIntervalMs: 500

    //CPU polling
    property int cpuPolling: 0
    property double cpuUsagePercent: 0
    property var cpuUsagePercentPerCore: []
    Process {
        id: cpuPoll
        command: ["cat", "/proc/stat"]
        running: true
        property int previousIdle: 0
        property int previousTotal: 0
        property var previousCoreStats: ({})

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

                let usage = 0;

                if (previous && total > previous.total) {
                    const deltaTotal = total - previous.total;
                    const deltaIdle = idle - previous.idle;

                    usage = Math.max(0, Math.min(100, 100 * (1 - deltaIdle / deltaTotal)));
                }

                if (isAggregate) {
                    root.cpuUsagePercent = usage;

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
                    const usages = root.cpuUsagePercentPerCore.slice();
                    usages[core] = usage;
                    root.cpuUsagePercentPerCore = usages;
                }
            }
        }
    }
    Timer {
        interval: root.pollIntervalMs
        repeat: true
        running: root.cpuPolling > 0
        onTriggered: {
            cpuPoll.running = true;
        }
    }

    //RAM polling
    property int memoryPolling: 0
    property double memoryUsageGiB: memoryMaxGiB - memoryAvailGiB
    property double memoryAvailGiB: memoryPoll.availKiB / 1024 / 1024
    property double memoryMaxGiB: memoryPoll.totalKiB / 1024 / 1024
    Process {
        id: memoryPoll

        command: ["cat", "/proc/meminfo"]
        running: true
        property int totalKiB: 0
        property int availKiB: 0

        stdout: StdioCollector {
            id: output

            onStreamFinished: {
                const total = output.text.match(/^MemTotal:\s+(\d+)/m);
                const available = output.text.match(/^MemAvailable:\s+(\d+)/m);

                if (!total || !available)
                    return;
                memoryPoll.totalKiB = Number(total[1]);
                memoryPoll.availKiB = Number(available[1]);
            }
        }
    }

    Timer {
        interval: root.pollIntervalMs
        repeat: true
        running: root.memoryPolling > 0

        onTriggered: {
            if (!memoryPoll.running)
                memoryPoll.running = true;
        }
    }
}
