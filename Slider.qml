import qs
import Quickshell
import QtQuick

HoverArea {
    id: root

    property int buttonExtraSize: 16
    property var changeValue: function (newValue) {
        console.log(newValue);
        bar.progress = newValue;
    }

    property alias value: bar.progress
    property alias progress: bar.progress
    hoverColor: "transparent"
    ProgressBar {
        id: bar
        text: ""
        width: parent.width - root.buttonExtraSize
        height: parent.height - root.buttonExtraSize
        anchors.centerIn: parent
        borderShowing: root.containsMouse
        borderColor: Matugen.primary
        emptyColor: Matugen.primary_container
        fillColor: Matugen.primary
    }
    onClicked: function (mouse) {
        let value;
        if (bar.vertical) {
            let y = mouse.y - root.buttonExtraSize / 2;
            value = (bar.height - y) / bar.height;
        } else {
            let x = mouse.y - root.buttonExtraSize / 2;
            value = x / bar.width;
        }
        root.changeValue(Math.round(bar.start + value * (bar.end - bar.start)));
    }
    MouseArea {
        id: sliderButton
        width: Math.min(root.width, root.height)
        height: width
        hoverEnabled: true
        x: bar.vertical ? 0 : bar.progressSize - width / 2
        y: bar.vertical ? parent.height - bar.progressSize - width / 2 : 0
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Matugen.on_primary_container
            border.color: sliderButton.containsMouse ? Matugen.on_primary : "transparent"
            border.width: 1
            Behavior on border.color {
                ColorAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }
        }
    }
}
