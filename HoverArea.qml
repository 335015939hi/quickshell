import QtQuick
import qs

MouseArea {
    id: root

    // HoverArea is the common base for clickable shell primitives.
    focusPolicy: Qt.StrongFocus
    property bool keyboardActivation: true

    property color hoverColor: Matugen.primary_container_a
    property int cornerRadius: Globals.spacing
    property alias radius: root.cornerRadius
    property string tooltip: ""

    hoverEnabled: true

    Keys.onPressed: event => {
        if (!root.enabled || !root.keyboardActivation)
            return;

        if (event.key === Qt.Key_Space
                || event.key === Qt.Key_Return
                || event.key === Qt.Key_Enter) {
            if (!event.isAutoRepeat)
                root.clicked(null);

            event.accepted = true;
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        opacity: root.containsMouse || root.activeFocus ? 1 : 0
        color: root.hoverColor

        Behavior on opacity {
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
    }

    BarTooltip {
        text: root.tooltip
    }
}
