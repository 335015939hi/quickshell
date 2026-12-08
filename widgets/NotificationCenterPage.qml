import Quickshell
import QtQuick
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

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: NotificationService.activeCount > 0
                          ? NotificationService.activeCount + " active"
                          : "No active notifications"
                    color: Matugen.on_surface
                    font.pixelSize: 12
                    opacity: 0.7
                }

                HoverArea {
                    Layout.preferredWidth: clearLabel.implicitWidth + 2 * Globals.spacing
                    Layout.preferredHeight: 32
                    radius: 8
                    enabled: NotificationService.activeCount > 0 || NotificationService.history.count > 0
                    opacity: enabled ? 1 : 0.4
                    tooltip: "Clear all non-resident notifications"

                    Text {
                        id: clearLabel
                        anchors.centerIn: parent
                        text: "Clear notifications"
                        color: Matugen.on_surface
                        font.pixelSize: 12
                    }

                    onClicked: NotificationService.clearNotifications()
                }
            }

            Repeater {
                model: NotificationService.centerNotifications

                delegate: NotificationCard {
                    required property var modelData
                    entry: modelData
                    notif: modelData.notification
                    inCenter: true
                    allowExpiry: false
                    Layout.fillWidth: true
                }
            }

            Rows.Seperator {
                visible: NotificationService.centerNotifications.values.length > 0 && NotificationService.history.count > 0
            }

            Repeater {
                model: NotificationService.history

                delegate: NotificationCard {
                    required property var modelData
                    required property int index
                    notif: modelData
                    isHistory: true
                    historyIndex: index
                    allowExpiry: false
                    Layout.fillWidth: true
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
