import QtQuick

Rectangle {
    id: root
    property double start: 0
    property double end: 100
    required property double progress
    property string text: 100 * progress / (end - start) + "%"

    property int borderWidth: 1
    property color borderColor: Matugen.primary
    property color emptyColor: Matugen.primary_container
    property color fillColor: Matugen.primary
    property color textColor: Matugen.surface
    property int textSize: ((vertical ? width : height) - borderWidth) / 2
    property bool borderShowing: true

    height: 6
    width: parent.width
    implicitHeight: height
    implicitWidth: width
    readonly property bool vertical: height > width
    readonly property int progressSize: (vertical ? height : width) * progress / (end - start)
    radius: vertical ? width / 2 : height / 2

    color: "transparent"
    border.width: root.borderWidth
    border.color: borderShowing ? root.borderColor : "transparent"

    Rectangle {
        id: bar
        color: "transparent"
        width: parent.width - 2 * root.borderWidth
        height: parent.height - 2 * root.borderWidth
        anchors.centerIn: parent
        clip: true

        //empty fill
        Rectangle {
            color: emptyColor
            width: parent.width
            height: parent.height
            radius: root.radius
        }
        //actual bar
        Rectangle {
            width: (vertical ? parent.width : root.progressSize)
            height: (vertical ? root.progressSize : parent.height)
            anchors.bottom: parent.bottom
            //radius: root.radius
            //color: fillColor
            color: "transparent"
            clip: true
            Rectangle {
                anchors.bottom: parent.bottom
                width: bar.width
                height: bar.height
                radius: root.radius
                color: fillColor
            }
        }
        Text {
            anchors.centerIn: parent
            text: root.text
            color: root.textColor
            font.pixelSize: root.textSize
            rotation: vertical ? -90 : 0
        }
    }
    Behavior on border.color {
        ColorAnimation {
            duration: Globals.animationTime
            easing.type: Easing.InOutCubic
        }
    }
}
