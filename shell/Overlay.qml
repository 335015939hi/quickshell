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

    // The first valid brightness value is the initial hardware read, not
    // a user adjustment. Keep this bookkeeping local to the OSD.
    property int previousBrightnessValue: BrightnessService.brightnessValue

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
                    id: brightnessContainer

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
                        anchors.fill: parent
                    }

                    // Only hovering the brightness control pauses its timer.
                    // Toasts appearing/disappearing elsewhere cannot affect it.
                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered) {
                                brightnessHideTimer.stop();
                            } else if (root.showBrightness) {
                                brightnessHideTimer.restart();
                            }
                        }
                    }
                }
                Rectangle {
                    id: audioContainer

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

                    // Only hovering the audio control pauses its timer.
                    // Toasts appearing/disappearing elsewhere cannot affect it.
                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered) {
                                audioHideTimer.stop();
                            } else if (root.showVolume) {
                                audioHideTimer.restart();
                            }
                        }
                    }
                }
                Repeater {
                    model: NotificationService.popupNotifications

                    delegate: NotificationCard {
                        required property int uid

                        property var notificationEntry: NotificationService.findEntryByUid(uid)

                        entry: notificationEntry
                        notif: notificationEntry ? notificationEntry.notification : null
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

    Connections {
        target: BrightnessService

        function onBrightnessValueChanged() {
            const previousValue = root.previousBrightnessValue;
            root.previousBrightnessValue = BrightnessService.brightnessValue;

            // -1 means no valid hardware value has been read yet.
            if (previousValue < 0)
                return;

            if (Globals.suspendBrightnessChangePopup <= 0) {
                root.showBrightness = true;
                root.expanded = true;
                brightnessHideTimer.restart();
            }
        }
    }

    Connections {
        target: AudioService

        function onVolumeChanged() {
            if (Globals.suspendAudioChangePopup <= 0) {
                root.showVolume = true;
                root.expanded = true;
                audioHideTimer.restart();
            }
        }

        function onMutedChanged() {
            if (Globals.suspendAudioChangePopup <= 0) {
                root.showVolume = true;
                root.expanded = true;
                audioHideTimer.restart();
            }
        }
    }

    // Notifications own the overlay only while there are toast cards in the
    // popup queue. Removing the final toast closes it immediately unless one
    // of the independent media popups is still active.
    Connections {
        target: NotificationService

        function onPopupCountChanged() {
            if (NotificationService.popupCount > 0)
                root.expanded = true;
            else
                root.closeIfIdle();
        }
    }

    // Notification layout/queue changes must not affect media timers.
    // In particular, a new toast changing the overlay's hover geometry must
    // not stop or restart either media timeout.

    function closeIfIdle() {
        if (NotificationService.popupCount === 0
                && !root.showBrightness
                && !root.showVolume) {
            root.expanded = false;
        }
    }

    // Each media timer is restarted only by a change to its own service.
    // Notification queue changes only affect closeIfIdle(), never these timers.
    Timer {
        id: brightnessHideTimer

        interval: Globals.animationTime * 4
        repeat: false

        onTriggered: {
            root.showBrightness = false;
            root.closeIfIdle();
        }
    }

    Timer {
        id: audioHideTimer

        interval: Globals.animationTime * 4
        repeat: false

        onTriggered: {
            root.showVolume = false;
            root.closeIfIdle();
        }
    }
}
