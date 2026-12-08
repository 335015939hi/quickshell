import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs

HoverArea {
    id: root

    required property var notif

    property color foreground: Matugen.on_surface
    property color accent: Matugen.primary

    property bool closing: false
    property real remaining: 1.0
    property int defaultTimeoutMs: 5000

    signal removalFinished

    // Notification properties
    readonly property int notificationId: notif.id
    readonly property string appName: notif.appName
    readonly property string appIcon: notif.appIcon
    readonly property string desktopEntry: notif.desktopEntry
    readonly property string summary: notif.summary
    readonly property string body: notif.body
    readonly property string image: notif.image

    readonly property int urgency: notif.urgency
    readonly property bool isCritical: urgency === NotificationUrgency.Critical
    readonly property bool isLowUrgency: urgency === NotificationUrgency.Low

    readonly property bool isResident: notif.resident
    readonly property bool isTransient: notif.transient
    readonly property bool isTracked: notif.tracked
    readonly property bool fromLastGeneration: notif.lastGeneration

    readonly property var hints: notif.hints
    readonly property var actions: notif.actions

    readonly property bool hasActionIcons: notif.hasActionIcons
    readonly property bool hasInlineReply: notif.hasInlineReply
    readonly property string inlineReplyPlaceholder: notif.inlineReplyPlaceholder

    readonly property color urgencyColor: isCritical ? Matugen.error : isLowUrgency ? Matugen.outline : accent

    // expireTimeout is in seconds.
    // Negative: use the default timeout.
    // Zero: do not expire automatically.
    readonly property int timeoutMs: {
        const seconds = Number(notif.expireTimeout);

        if (!Number.isFinite(seconds) || seconds < 0)
            return defaultTimeoutMs;

        return Math.round(seconds * 1000);
    }

    // The default action is hidden from the button row.
    // When action icons are supported, identifiers become icon names,
    // so all actions must be displayed.
    readonly property var visibleActions: {
        const list = notif.actions || [];

        if (notif.hasActionIcons)
            return list;

        return list.filter(a => a.identifier !== "default");
    }

    width: 360

    // Do not assign implicitHeight. HoverArea already calculates it
    // from its content. Calculate the actual height from the layout.
    height: contentColumn.implicitHeight + 2 * Globals.spacing

    opacity: closing ? 0 : 1
    enabled: !closing

    Behavior on opacity {
        NumberAnimation {
            duration: Globals.animationTime
            easing.type: Easing.OutCubic
        }
    }

    tooltip: {
        const urgencyName = isCritical ? "Critical" : isLowUrgency ? "Low" : "Normal";

        return "Notification #" + notificationId + "\nUrgency: " + urgencyName + (isResident ? "\nResident" : "") + (isTransient ? "\nTransient" : "") + (fromLastGeneration ? "\nRestored after reload" : "");
    }

    function applicationIconSource() {
        const icon = appIcon || desktopEntry || "application-x-executable";

        if (icon.startsWith("/") || icon.startsWith("file:") || icon.includes("://")) {
            return Quickshell.iconPath(icon);
        }

        return Quickshell.iconPath("application-x-executable");
    }

    function activateDefaultAction() {
        // The identifier is replaced with an icon name when
        // action icons are supported. In that case, we cannot
        // reliably identify the default action through this API.
        if (!hasActionIcons) {
            const action = actions.find(a => a.identifier === "default");

            if (action) {
                action.invoke();
                return;
            }
        }

        notif.dismiss();
    }

    function sendReply() {
        const text = replyField.text.trim();

        if (!text || !hasInlineReply)
            return;

        notif.sendInlineReply(text);
        replyField.clear();
    }

    // Keep the notification alive until its exit animation finishes.
    RetainableLock {
        object: root.notif
        locked: true
    }

    ColumnLayout {
        id: contentColumn

        anchors.centerIn: parent
        width: parent.width - 2 * Globals.spacing
        spacing: Globals.spacing

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Globals.spacing

            IconImage {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignTop

                source: root.applicationIconSource()
                asynchronous: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true

                    text: root.appName || root.desktopEntry || "Notification"

                    color: root.foreground
                    opacity: 0.7
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true

                    visible: root.summary.length > 0
                    text: root.summary

                    color: root.foreground
                    font.pixelSize: 14
                    font.bold: true

                    wrapMode: Text.Wrap
                }
            }

            // Urgency indicator
            Rectangle {
                Layout.preferredWidth: 7
                Layout.preferredHeight: 7

                radius: 4
                color: root.urgencyColor
            }

            // Dismiss
            HoverArea {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28

                radius: 8
                tooltip: "Dismiss"

                Text {
                    anchors.fill: parent

                    text: "×"
                    color: root.foreground
                    font.pixelSize: 22

                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                onClicked: root.notif.dismiss()
            }
        }

        // Body, including markup and hyperlinks
        Text {
            Layout.fillWidth: true

            visible: root.body.length > 0

            text: root.body
            textFormat: Text.AutoText

            color: root.foreground
            linkColor: root.accent

            font.pixelSize: 13
            wrapMode: Text.Wrap

            onLinkActivated: link => Qt.openUrlExternally(link)
        }

        // Attached image
        Image {
            Layout.fillWidth: true
            Layout.preferredHeight: root.image.length > 0 ? 140 : 0

            visible: root.image.length > 0

            source: root.image
            sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))

            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }

        // Action buttons
        Flow {
            id: actionsFlow

            Layout.fillWidth: true
            Layout.preferredHeight: height

            height: childrenRect.height
            spacing: 6

            visible: root.visibleActions.length > 0

            Repeater {
                model: root.visibleActions

                delegate: HoverArea {
                    id: actionButton

                    required property var modelData

                    property string displayText: modelData.text || (root.hasActionIcons ? "" : "Click")

                    width: Math.min(actionsFlow.width, Math.max(64, actionLabel.implicitWidth + (root.hasActionIcons ? 42 : 20)))

                    height: 32
                    radius: 8

                    Row {
                        anchors.centerIn: parent
                        spacing: 6

                        Icon {
                            visible: root.hasActionIcons

                            icon: actionButton.modelData.identifier
                            size: 16
                            color: root.foreground
                        }

                        Text {
                            id: actionLabel

                            text: actionButton.displayText
                            color: root.foreground

                            font.pixelSize: 12
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    onClicked: actionButton.modelData.invoke()
                }
            }
        }

        // Inline reply
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            visible: root.hasInlineReply

            TextField {
                id: replyField

                Layout.fillWidth: true
                Layout.preferredHeight: 36

                placeholderText: root.inlineReplyPlaceholder || "Reply..."

                color: root.foreground
                font.pixelSize: 13

                selectByMouse: true

                background: Rectangle {
                    radius: 8

                    color: Matugen.surface_container_high_a
                    border.width: 1
                    border.color: Matugen.outline_a
                }

                onAccepted: root.sendReply()
            }

            HoverArea {
                Layout.preferredWidth: 64
                Layout.preferredHeight: 36

                radius: 8

                enabled: replyField.text.trim().length > 0
                opacity: enabled ? 1 : 0.4

                Text {
                    anchors.centerIn: parent

                    text: "Send"
                    color: root.foreground
                    font.pixelSize: 12
                }

                onClicked: root.sendReply()
            }
        }

        // Expiration progress
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 3

            visible: root.timeoutMs > 0

            radius: 2
            color: Matugen.on_surface_a

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom

                width: parent.width * root.remaining

                radius: 2
                color: root.urgencyColor
            }
        }
    }

    // Lifetime timer
    NumberAnimation {
        id: expiryAnimation

        target: root
        property: "remaining"

        from: 1
        to: 0

        duration: root.timeoutMs
        running: root.timeoutMs > 0 && !root.closing && !root.finished

        paused: running && (root.containsMouse || replyField.activeFocus)

        easing.type: Easing.Linear

        onFinished: {
            if (root.isTracked && !root.closing)
                root.notif.expire();
        }
    }

    // Removal animation
    Timer {
        id: removalTimer

        interval: Globals.animationTime + 20
        repeat: false

        onTriggered: root.removalFinished()
    }

    onClicked: root.activateDefaultAction()

    onClosingChanged: {
        if (closing && !removalTimer.running) {
            expiryAnimation.stop();
            removalTimer.start();
        }
    }
}
