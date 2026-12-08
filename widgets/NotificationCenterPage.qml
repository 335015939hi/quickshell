import Quickshell
import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import QtQuick.Controls
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "Notifications"
    component: ScrollView {
        id: proot
        clip: true
        contentWidth: availableWidth
        ScrollBar.vertical.policy: ScrollBar.AsNeeded
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ColumnLayout {
            width: proot.availableWidth
            spacing: Globals.spacing

            Repeater {
                model: NotificationService.notifications.trackedNotifications
                delegate: NotificationCard {
                    required property var modelData
                    notif: modelData
                    Layout.fillWidth: true
                    defaultTimeoutMs: 0
                }
            }

            Repeater {
                model: NotificationService.expired
                delegate: NotificationCard {
                    required property var modelData
                    notif: modelData
                    Layout.fillWidth: true
                    defaultTimeoutMs: 0
                }
            }

            Rows.Seperator {
                visible: ((NotificationService.expired.length + NotificationService.notifications.trackedNotifications.length) > 0) && NotificationService.history.values.length > 0
            }

            Repeater {
                model: NotificationService.history
                delegate: NotificationCard {
                    required property var modelData
                    notif: modelData
                    Layout.fillWidth: true
                    defaultTimeoutMs: 0
                }
            }
        }

        Component.onCompleted: {
            NotificationService.suspendNotificationPopup++;
        }
        Component.onDestruction: {
            NotificationService.suspendNotificationPopup--;
        }
    }
}
