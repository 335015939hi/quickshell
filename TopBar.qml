import QtQuick
import Quickshell
import QtQuick.Controls
import QtQuick.Layouts
import qs.widgets
import qs

Slide {
    id: root
    background: Matugen.surface_a
    edge: "top"
    slideHeight: 300
    focusable: true

    //border
    Rectangle {
        height: 1
        opacity: (!root.fullyHidden || root.expanded || root.preparing) ? 1 : 0
        color: Matugen.primary
        anchors.right: parent.right
        anchors.left: parent.left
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
            ColumnLayout {
                anchors.fill: parent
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
                        ScrollView {
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            contentHeight: availableHeight
                            ScrollBar.vertical.policy: ScrollBar.AlwaysOff
                            ScrollBar.horizontal.policy: ScrollBar.AsNeeded
                            Flow {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                CPU {
                                    width: 2 * height
                                    height: stack.height
                                }
                                RAM {
                                    width: 6 * height
                                    height: stack.height / 2
                                }
                            }
                        }
                    }
                }
                Item {
                    height: Globals.spacing
                }
            }
        }
    }
}
