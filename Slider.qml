import qs
import Quickshell
import QtQuick

HoverArea {
    id: root

    // A slider is adjusted with the arrow keys, not activated like a button.
    keyboardActivation: false

    property int buttonExtraSize: height / 1.5
    property real stepSize: 1
    readonly property real pageStepSize: Math.max(stepSize, Math.abs(end - start) / 10)

    property var changeValue: function (newValue) {
        bar.progress = newValue;
    }

    property alias value: bar.progress
    property alias progress: bar.progress
    property alias start: bar.start
    property alias end: bar.end

    property alias borderWidth: bar.borderWidth
    property alias borderColor: bar.borderColor
    property alias emptyColor: bar.emptyColor
    property alias fillColor: bar.fillColor

    property bool _animation: true //internal use

    function setValueAt(point) {
        const p = bar.mapFromItem(root, point);

        const fraction = bar.vertical ? 1 - p.y / bar.height : p.x / bar.width;

        const clamped = Math.max(0, Math.min(1, fraction));

        root.changeValue(Math.round(bar.start + clamped * (bar.end - bar.start)));
    }

    function adjustBy(amount) {
        const minimum = Math.min(bar.start, bar.end);
        const maximum = Math.max(bar.start, bar.end);
        const nextValue = Math.max(minimum, Math.min(maximum, bar.progress + amount));

        root.changeValue(nextValue);
    }

    Keys.onPressed: event => {
        let direction = 0;

        if (event.key === Qt.Key_Home) {
            root.changeValue(Math.min(bar.start, bar.end));
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_End) {
            root.changeValue(Math.max(bar.start, bar.end));
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_PageUp) {
            direction = 1;
        } else if (event.key === Qt.Key_PageDown) {
            direction = -1;
        } else if (bar.vertical) {
            if (event.key === Qt.Key_Up)
                direction = 1;
            else if (event.key === Qt.Key_Down)
                direction = -1;
        } else {
            if (event.key === Qt.Key_Right)
                direction = 1;
            else if (event.key === Qt.Key_Left)
                direction = -1;
        }

        if (direction !== 0) {
            root.adjustBy(direction * (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown ? root.pageStepSize : root.stepSize));
            event.accepted = true;
        }
    }

    ProgressBar {
        id: bar

        text: ""
        width: parent.width - root.buttonExtraSize
        height: parent.height - root.buttonExtraSize

        anchors.centerIn: parent

        borderShowing: root.containsMouse || root.activeFocus
        borderColor: Matugen.primary
        emptyColor: Matugen.primary_container
        fillColor: Matugen.primary

        Behavior on progress {
            enabled: root._animation
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
    }

    onClicked: function (mouse) {
        setValueAt(Qt.point(mouse.x, mouse.y));
    }

    // Handles clicks and dragging anywhere on the slider.
    DragHandler {
        id: sliderDrag

        target: null
        //dragThreshold: 0

        function updateValue() {
            if (bar.vertical && bar.height <= 0)
                return;

            if (!bar.vertical && bar.width <= 0)
                return;

            root.setValueAt(centroid.position);
        }

        onActiveChanged: {
            if (active) {
                updateValue();
                root._animation = false;
            } else {
                root._animation = true;
            }
        }

        onActiveTranslationChanged: {
            if (active)
                updateValue();
        }
    }

    // Slider thumb.
    Item {
        id: sliderButton

        width: Math.min(root.width, root.height)
        height: width

        x: bar.vertical ? 0 : bar.progressSize - width / 2
        y: bar.vertical ? parent.height - bar.progressSize - width / 2 : 0

        /*Behavior on x {
            enabled: root._animation
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
        Behavior on y {
            enabled: root._animation
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
          }*/

        HoverHandler {
            id: buttonHover
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2

            color: Matugen.on_primary_container

            border.color: buttonHover.hovered || root.activeFocus ? Matugen.on_primary : "transparent"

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
