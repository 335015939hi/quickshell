import QtQuick

Rectangle {
    id: root
    property int start: 0
    property int end: 100
    required property int progress
    property string text: 100 * progress / (end - start) + "%"

    property int borderWidth: 1
    property color borderColor: Matugen.primary
    property color emptyColor: Matugen.primary_container
    property color fillColor: Matugen.primary
    property color textColor: Matugen.on_primary
    property int textSize: height - borderWidth
    property bool borderShowing: true

    height: 6
    width: parent.width
    implicitHeight: height
    implicitWidth: width
    readonly property bool vertical: height > width
    readonly property int progressSize: (vertical ? height : width) * progress / (end - start)
    radius: vertical ? width / 2 : height / 2

    color: emptyColor
    //actual bar
    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: vertical ? parent.width : root.progressSize
        height: vertical ? root.progressSize : parent.height
        radius: parent.radius
        color: fillColor
    }
    //border
    Rectangle {
        id: borderRect
        anchors.fill: parent
        color: "transparent"
        opacity: root.borderShowing ? 1 : 0
        border.width: root.borderWidth
        border.color: root.borderColor
        radius: parent.radius
    }
    Text {
        anchors.centerIn: parent
        text: root.text
        color: root.textColor
        font.pixelSize: root.textSize
    }
}
