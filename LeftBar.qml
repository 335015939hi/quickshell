import QtQuick
import Quickshell
import QtQuick.Controls
import QtQuick.Layouts
import qs.widgets
import qs

Slide {
    id: root
    background: Matugen.surface_a
    edge: "left"
    slideWidth: 500
    focusable: true

    //border
    Rectangle {
        width: 1
        opacity: (!root.fullyHidden || root.expanded || root.preparing) ? 1 : 0
        color: Matugen.primary
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        Behavior on opacity {
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
    }

    Loader {
        height: parent.height
        width: parent.width - 2 * Globals.spacing
        anchors.centerIn: parent

        active: !root.fullyHidden || root.expanded || root.preparing
        sourceComponent: Component {
            RowLayout {
                anchors.fill: parent
                ColumnLayout {
                    Layout.fillWidth: true
                    RowLayout {
                        Layout.fillWidth: true
                        Item {
                            Layout.fillWidth: true
                        }
                        IconButton {
                            icon: "go-previous"
                            onClicked: {
                                if (stack.depth <= 1) {
                                    root.expanded = false;
                                } else {
                                    stack.pop();
                                }
                            }
                        }
                    }
                    StackView {
                        id: stack
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        initialItem: defaultPage
                        Component {
                            id: defaultPage
                            ColumnLayout {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                Clock {}
                                Item {
                                    Layout.fillHeight: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
