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
    property string lastText
    Component.onCompleted: {
        lastText = text;
    }
    onTextChanged: {
        console.log("last=" + lastText + " next=" + text);
        if (firstEnabled) {
            second.text = text;
            first.text = lastText;
        } else {
            second.text = lastText;
            first.text = text;
        }
        lastText = text;
        firstEnabled = !firstEnabled;
    }

    height: firstEnabled ? first.implicitHeight : second.implicitHeight
    width: firstEnabled ? first.implicitWidth : second.implicitWidth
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
            text: root.text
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
            opacity: root.firstEnabled ? 0 : 1
            horizontalAlignment: first.horizontalAlignment
            verticalAlignment: first.verticalAlignment
            Behavior on opacity {
                NumberAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }
        }
    }
}
