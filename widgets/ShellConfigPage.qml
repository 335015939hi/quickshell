//ScreenRecordPage.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "Settings"

    component: ScrollColumnLayout {
        id: proot

        Rows.Header {
            text: "System monitor"
        }
        Rows.Switch {
            text: "Background polling"
            checked: MiscConfig.systemBackgroundPoll
            onToggle: {
                MiscConfig.systemBackgroundPoll = !MiscConfig.systemBackgroundPoll;
            }
        }
        Rows.Input {
            label: "Poll interval (ms)"
            text: MiscConfig.pollIntervalMs + ""
            onAccepted: {
                let n = Number(text);
                if (!Number.isSafeInteger(n) || n < 1 || n > 60000) {
                    text = MiscConfig.pollIntervalMs + "";
                    return;
                }
                MiscConfig.pollIntervalMs = n;
            }
        }
        Rows.Input {
            label: "Units to remember"
            text: MiscConfig.sysmonRememberUnits + ""
            onAccepted: {
                let n = Number(text);
                if (!Number.isSafeInteger(n) || n < 1 || n > 100000) {
                    text = MiscConfig.sysmonRememberUnits + "";
                    return;
                }
                MiscConfig.sysmonRememberUnits = n;
            }
        }

        Rows.Header {
            text: "Session"
        }
        Rows.Input {
            label: "Lock screen command"
            text: MiscConfig.lockCmd
            onAccepted: MiscConfig.lockCmd = text
        }
        Rows.Input {
            label: "Sleep command"
            text: MiscConfig.sleepCmd
            onAccepted: MiscConfig.sleepCmd = text
        }
        Rows.Input {
            label: "Logout command"
            text: MiscConfig.logoutCmd
            onAccepted: MiscConfig.logoutCmd = text
        }
        Rows.Input {
            label: "Reboot command"
            text: MiscConfig.rebootCmd
            onAccepted: MiscConfig.rebootCmd = text
        }
        Rows.Input {
            label: "Shutdown command"
            text: MiscConfig.shutdownCmd
            onAccepted: MiscConfig.shutdownCmd = text
        }

        Rows.Header {
            text: "Other"
        }
        Rows.Row {
            Text {
                text: "Clear shader cache"
                color: Matugen.on_surface
            }
            onClicked: Quickshell.execDetached(["rm", "-r", ShaderService.cacheDirectory])
        }
    }
}
