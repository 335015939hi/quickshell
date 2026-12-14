import QtQuick

Item {
    id: root

    property string text
    property alias font: first.font
    property alias color: first.color
    property bool sizeChangeAnimation: true

    property alias horizontalAlignment: first.horizontalAlignment
    property alias verticalAlignment: first.verticalAlignment

    property bool firstEnabled: true
    property bool initialized: false

    Component.onCompleted: {
        first.text = text;
        second.text = text;
        initialized = true;
    }

    onTextChanged: {
        if (!initialized)
            return;

        if (firstEnabled)
            second.text = text;
        else
            first.text = text;

        firstEnabled = !firstEnabled;
    }

    width: firstEnabled ? first.implicitWidth : second.implicitWidth
    height: firstEnabled ? first.implicitHeight : second.implicitHeight

    Behavior on width {
        enabled: root.sizeChangeAnimation
        NumberAnimation {
            duration: Globals.animationTime
            easing.type: Easing.InOutCubic
        }
    }

    Behavior on height {
        enabled: root.sizeChangeAnimation
        NumberAnimation {
            duration: Globals.animationTime
            easing.type: Easing.InOutCubic
        }
    }

    Rectangle {
        color: "transparent"
        clip: root.sizeChangeAnimation
        anchors.fill: parent

        Text {
            id: first
            anchors.centerIn: parent
            opacity: root.firstEnabled ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }
        }

        Text {
            id: second
            anchors.centerIn: parent
            color: first.color
            font: first.font
            horizontalAlignment: first.horizontalAlignment
            verticalAlignment: first.verticalAlignment
            opacity: root.firstEnabled ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }
        }
    }
}
