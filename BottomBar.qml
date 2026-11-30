import QtQuick
import Quickshell.Widgets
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

    //border
    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Matugen.primary
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        opacity: (!root.fullyHidden || root.expanded || root.preparing) ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
    }

    Loader {
        height: parent.height - 2 * Globals.spacing
        width: parent.width
        anchors.centerIn: parent

        active: !root.fullyHidden || root.expanded || root.preparing
        sourceComponent: Component {
            Item {
                anchors.fill: parent
                ColumnLayout {
                    anchors.fill: parent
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
                            spacing: Globals.spacing
                            Item {
                                width: parent.spacing
                            }
                            Repeater {
                                model: Hyprland.workspaces
                                delegate: ColumnLayout {
                                    required property var modelData
                                    visible: Hyprland.focusedMonitor == modelData.monitor
                                    HoverArea {
                                        id: oneWorkspaceArea
                                        readonly property int _height: scrollView.implicitHeight / 2 - 2 * Globals.spacing
                                        implicitWidth: modelData.monitor.width * _height / modelData.monitor.height
                                        implicitHeight: _height
                                        Rectangle {
                                            id: oneWorkspaceBorder
                                            clip: true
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
                                            Flow {
                                                anchors.centerIn: parent
                                                width: parent.implicitWidth - 2 * parent.border.width - Math.floor(parent.radius / 1.4)
                                                height: parent.implicitHeight - 2 * parent.border.width - Math.floor(parent.radius / 1.4)
                                                Repeater {
                                                    model: modelData.toplevels
                                                    delegate: IconImage {
                                                        Layout.alignment: Qt.AlignVCenter
                                                        required property var modelData
                                                        source: root.windowAppId(modelData)
                                                        width: Math.floor(Math.sqrt(parent.width * parent.height) / 4)
                                                        height: width
                                                    }
                                                }
                                            }
                                        }
                                        onClicked: {
                                            modelData.activate();
                                        }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Item {
                                            Layout.fillWidth: true
                                        }
                                        Text {
                                            color: Matugen.on_surface
                                            text: modelData.name + (Hyprland.monitors.values.length > 1 ? " (" + modelData.monitor.name + ")" : "")
                                        }
                                        Item {
                                            Layout.fillWidth: true
                                        }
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
    function windowAppId(window) {
        let appId = window.wayland ? window.wayland.appId : "";

        let ipc = window.lastIpcObject;

        let candidates = [];

        if (appId)
            candidates.push(appId);

        if (ipc) {
            if (ipc.initialClass)
                candidates.push(ipc.initialClass);

            if (ipc.class)
                candidates.push(ipc.class);
        }

        for (let candidate of candidates) {
            let entry = DesktopEntries.heuristicLookup(candidate);

            if (!entry)
                entry = DesktopEntries.byId(candidate);

            if (entry)
                return Quickshell.iconPath(entry.icon);
        }

        return Quickshell.iconPath("application-x-executable");
    }
}
