import QtQuick
import qs

Item {
    id: root

    property int inputCount: 0
    property int uiSize: 0
    property int nextUid: 0
    property bool cleared: true
    property bool submitting: false

    readonly property int baseUiSize: Math.min(width, height)

    ListModel {
        id: segments
    }

    function recalculatePositions() {
        let position = 0;

        for (let i = 0; i < segments.count; i++) {
            const segment = segments.get(i);

            if (segment.positionIndex !== position)
                segments.setProperty(i, "positionIndex", position);

            if (!segment.removing)
                position++;
        }
    }

    function removeSegment(uid) {
        for (let i = 0; i < segments.count; i++) {
            if (segments.get(i).uid === uid) {
                segments.remove(i);
                recalculatePositions();
                return;
            }
        }
    }

    function backspace() {
        // Find the last character that hasn't started exiting.
        for (let i = segments.count - 1; i >= 0; i--) {
            if (!segments.get(i).removing) {
                segments.setProperty(i, "removing", true);
                inputCount--;
                recalculatePositions();
                return;
            }
        }
    }

    function input() {
        cleared = false;

        segments.append({
            uid: nextUid++,
            positionIndex: inputCount,
            removing: false
        });

        inputCount++;
        recalculatePositions();
    }

    function submit() {
        root.submitting = true;
    }

    function clear() {
        for (let i = 0; i < segments.count; i++) {
            if (!segments.get(i).removing)
                segments.setProperty(i, "removing", true);
        }

        inputCount = 0;
        recalculatePositions();
        cleared = true;
    }

    function failed() {
        root.submitting = false;
        clear();
    }

    onClearedChanged: {
        root.submitting = false;
        uiSize = cleared ? 0 : baseUiSize;
    }

    Behavior on uiSize {
        NumberAnimation {
            duration: Globals.animationTime
            easing.type: Easing.InOutCubic
        }
    }

    Item {
        id: ui

        anchors.centerIn: parent
        width: root.uiSize
        height: root.uiSize

        property real rotateAngle: 0

        // Angular velocity, in radians per second.
        property real rotationSpeed: root.submitting ? 2 * Math.PI : 2 * Math.PI / 4

        // Smoothly accelerate/decelerate.
        Behavior on rotationSpeed {
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }

        // Continuous rotation.
        FrameAnimation {
            running: cleared === false
            onTriggered: {
                ui.rotateAngle = (ui.rotateAngle - ui.rotationSpeed * frameTime) % (2 * Math.PI);
            }
        }

        Repeater {
            model: segments

            delegate: Rectangle {
                id: segment

                required property int index
                required property int uid
                required property int positionIndex
                required property bool removing
                property real orbitProgress: 0

                property real angle: (positionIndex / Math.max(1, root.inputCount)) * Math.PI * 2 - Math.PI / 2

                width: ui.width / Math.max(1, root.inputCount)
                height: width

                radius: width / 2

                x: ui.width / 2 + Math.cos(angle + ui.rotateAngle) * ui.width * 0.36 * orbitProgress - width / 2

                y: ui.height / 2 + Math.sin(angle + ui.rotateAngle) * ui.height * 0.36 * orbitProgress - height / 2

                color: Matugen.primary

                Behavior on color {
                    ColorAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }

                // Entrance animation
                opacity: 0
                scale: 0

                Component.onCompleted: {
                    opacity = 1;
                    scale = 1;
                    enterAnimation.start();
                }

                // Position animation
                Behavior on angle {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }

                // Resizing animation
                Behavior on width {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.OutBack
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.OutCubic
                    }
                }

                // Exit animation
                onRemovingChanged: {
                    if (removing) {
                        enterAnimation.stop();
                        exitAnimation.start();
                    }
                }

                ParallelAnimation {
                    id: exitAnimation

                    NumberAnimation {
                        target: segment
                        property: "opacity"
                        to: 0
                        duration: Globals.animationTime
                        easing.type: Easing.InCubic
                    }

                    NumberAnimation {
                        target: segment
                        property: "scale"
                        to: 0
                        duration: Globals.animationTime
                        easing.type: Easing.InBack
                    }

                    onFinished: root.removeSegment(segment.uid)
                }

                ParallelAnimation {
                    id: enterAnimation

                    NumberAnimation {
                        target: segment
                        property: "orbitProgress"
                        from: 0
                        to: 1
                        duration: Globals.animationTime
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation {
                        target: segment
                        property: "scale"
                        from: 0
                        to: 1
                        duration: Globals.animationTime
                        easing.type: Easing.OutBack
                    }
                }
            }
        }
    }
}
