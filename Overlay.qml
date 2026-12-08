import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.widgets

PanelWindow {
    id: root

    property bool expanded: false
    property bool fullyHidden: true

    property bool showBrightness: false
    property bool showVolume: false

    implicitWidth: 500
    property real contentHeight: 0
    implicitHeight: root.contentHeight

    anchors.top: true
    anchors.right: true
    WlrLayershell.layer: WlrLayer.Overlay
    exclusiveZone: -1
    color: "transparent"
    margins.top: expanded ? 0 : -height
    Behavior on margins.top {
        SequentialAnimation {
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
            ScriptAction {
                script: {
                    if (!root.expanded) {
                        root.showVolume = root.showBrightness = false;
                        root.fullyHidden = true;
                    }
                }
            }
        }
    }
    onExpandedChanged: {
        fullyHidden = false;
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        height: parent.height + 1
        width: parent.width + 1
        color: Matugen.surface_a
        bottomLeftRadius: 2 * Globals.spacing
        border.width: 1
        border.color: Matugen.primary
    }

    Loader {
        id: loader

        active: root.expanded || !root.fullyHidden
        width: root.width - 2 * Globals.spacing
        anchors.centerIn: parent

        onLoaded: root.contentHeight = implicitHeight + 2 * Globals.spacing
        onImplicitHeightChanged: {
            if (active)
                root.contentHeight = implicitHeight + 2 * Globals.spacing;
        }

        sourceComponent: Component {
            ColumnLayout {
                id: layoutRoot
                spacing: 0

                Rectangle {
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.showBrightness ? brightness.implicitHeight : 0
                    clip: true
                    Behavior on height {
                        NumberAnimation {
                            duration: Globals.animationTime
                            easing.type: Easing.InOutCubic
                        }
                    }

                    BrightnessSlider {
                        id: brightness
                        suspendBrightnessChangePopup: false
                        //implicitHeight: 20
                        anchors.fill: parent
                    }
                }
                Rectangle {
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.showVolume ? audio.implicitHeight : 0
                    clip: true
                    Behavior on height {
                        NumberAnimation {
                            duration: Globals.animationTime
                            easing.type: Easing.InOutCubic
                        }
                    }

                    AudioSlider {
                        id: audio
                        suspendAudioChangePopup: false
                        anchors.fill: parent
                    }
                }
                Repeater {
                    model: NotificationService.notifications.trackedNotifications
                    delegate: NotificationCard {
                        required property var modelData
                        notif: modelData
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

    Connections {
        target: BrightnessService
        function onBrightnessValueChanged() {
            if (Globals.suspendBrightnessChangePopup <= 0) {
                root.showBrightness = true;
                root.expand();
            }
        }
    }
    Connections {
        target: AudioService

        function onVolumeChanged() {
            if (Globals.suspendAudioChangePopup <= 0) {
                root.showVolume = true;
                root.expand();
            }
        }
        function onMutedChanged() {
            if (Globals.suspendAudioChangePopup <= 0) {
                root.showVolume = true;
                root.expand();
            }
        }
    }
    Connections {
        target: NotificationService.notifications
        function onNotification(notification) {
            if (NotificationService.suspendNotificationPopup <= 0) {
                root.expand();
                console.log("New notification:", notification.summary);
            }
        }
    }
    Connections {
        target: NotificationService.notifications.trackedNotifications

        function onObjectRemovedPost(notification, index) {
            if (NotificationService.notifications.trackedNotifications.values.length === 0) {
                if (!(root.showVolume && root.showBrightness)) {
                    root.expanded = false;
                }
            }
        }
    }
    Connections {
        target: NotificationService
        function onSuspendNotificationPopupChanged() {
            if (!(root.showVolume && root.showBrightness)) {
                root.expanded = false;
            }
        }
    }
    HoverHandler {
        id: hover
    }
    function expand() {
        root.expanded = true;
        hideTimer.restart();
    }
    Timer {
        id: hideTimer
        interval: Globals.animationTime * 4
        running: root.expanded && !hover.hovered && NotificationService.notifications.trackedNotifications.values.length == 0
        onTriggered: {
            root.expanded = false;
        }
    }
}
