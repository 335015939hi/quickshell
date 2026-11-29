import QtQuick
import Quickshell
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.widgets
import qs

Slide {
    id: root
    background: Matugen.surface_a
    edge: "bottom"
    slideHeight: 250
    focusable: true
    Loader {
        anchors.fill: parent

        active: !root.fullyHidden || root.expanded || root.preparing
        sourceComponent: Component {
            Item {
                anchors.fill: parent
                ColumnLayout {
                    anchors.fill: parent
                    //border
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Matugen.primary
                    }
                    ScrollView {
                        id: scrollView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: availableHeight
                        ScrollBar.vertical.policy: ScrollBar.AlwaysOff
                        ScrollBar.horizontal.policy: ScrollBar.AsNeeded
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 8
                            Item {
                                width: parent.spacing
                            }
                            Repeater {
                                model: Hyprland.workspaces
                                delegate: ColumnLayout {
                                    required property var modelData
                                    HoverArea {
                                        readonly property int _height: scrollView.implicitHeight / 2 - 16
                                        implicitWidth: modelData.monitor.width * _height / modelData.monitor.height
                                        implicitHeight: _height
                                        Rectangle {
                                            color: "transparent"
                                            border.width: 2
                                            border.color: modelData.focused ? Matugen.primary : Matugen.outline
                                            implicitWidth: parent.implicitWidth
                                            implicitHeight: parent.implicitHeight
                                            radius: parent.radius
                                            Behavior on border.color {
                                                ColorAnimation {
                                                    duration: Globals.animationTime
                                                    easing.type: Easing.InOutCubic
                                                }
                                            }
                                        }
                                        onClicked: {
                                            modelData.activate();
                                        }
                                    }
                                    Text {
                                        color: Matugen.on_surface
                                        text: modelData.name
                                    }
                                }
                            }
                            Item {
                                width: parent.spacing
                            }
                        }
                    }
                }
            }
        }
    }
}
