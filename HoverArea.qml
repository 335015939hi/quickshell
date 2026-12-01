import QtQuick

MouseArea {
    id: root
    property color hoverColor: Matugen.primary_container_a
    property int cornerRadius: Math.min(implicitWidth, implicitHeight) / 4
    property alias radius: root.cornerRadius
    property string tooltip: ""

    implicitWidth: width ? width : content.implicitWidth
    implicitHeight: height ? height : content.implicitHeight
    hoverEnabled: true
    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        opacity: root.containsMouse ? 1 : 0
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
