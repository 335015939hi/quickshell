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
                    RowLayout {
                        Item {
                            width: Globals.spacing
                        }
                        CrossFadeText {
                            id: windowName
                            text: window ? window.title : ""
                            property var window: null
                            color: Matugen.on_surface
                            sizeChangeAnimation:false
                        }
                    }
                    ScrollView {
                        id: scrollView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        //height: parent.height * 2 / 3
                        contentHeight: availableHeight
                        ScrollBar.vertical.policy: ScrollBar.AlwaysOff
                        ScrollBar.horizontal.policy: ScrollBar.AsNeeded
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Globals.spacing
                            RowLayout {
                                id: specialWorkspaceRoot
                                readonly property var specialWindows: {
                                    const ws = Hyprland.workspaces.values.find(w => w.name === "special:special");
                                    if (!ws)
                                        return [];

                                    return ws.toplevels.values ?? [];
                                }
                                height: scrollView.height / 4
                                Layout.preferredHeight: height
                                Layout.fillWidth: true
                                Item {
                                    width: Globals.spacing
                                }
                                Repeater {
                                    model: specialWorkspaceRoot.specialWindows
                                    delegate: IconButton {
                                        required property var modelData
                                        source: root.windowAppId(modelData)
                                        implicitWidth: implicitHeight
                                        implicitHeight: specialWorkspaceRoot.height
                                        onClicked: {
                                            root.moveWindow(modelData.address, "" + Hyprland.focusedMonitor.activeWorkspace.id);
                                        }
                                        onContainsMouseChanged: {
                                            if (containsMouse) {
                                                windowName.window = modelData;
                                            } else if (windowName.window == modelData) {
                                                windowName.window = null;
                                            }
                                        }
                                    }
                                }
                                Item {
                                    width: Globals.spacing
                                }
                            }
                            RowLayout {
                                id: workspacesView
                                Layout.fillWidth: true
                                //Layout.fillHeight: true
                                spacing: Globals.spacing
                                Item {
                                    width: Globals.spacing
                                }
                                //height: scrollView.height - specialWorkspaceRoot.height
                                Repeater {
                                    model: Hyprland.workspaces.values.filter(w => {
                                        return w.monitor && w.monitor == Hyprland.focusedMonitor && !w.name.startsWith("special:");
                                    })
                                    delegate: ColumnLayout {
                                        id: oneWorkspaceArea
                                        required property var modelData
                                        spacing: Globals.spacing
                                        readonly property bool isOnFocusedWorkspace: modelData.focused
                                        HoverArea {
                                            readonly property int _height: scrollView.implicitHeight - specialWorkspaceRoot.height - 3 * Globals.spacing - workspaceNameText.implicitHeight
                                            implicitWidth: modelData.monitor.width * _height / modelData.monitor.height
                                            implicitHeight: _height
                                            Rectangle {
                                                id: oneWorkspaceBorder
                                                clip: true
                                                color: "transparent"
                                                border.width: 2
                                                border.color: isOnFocusedWorkspace ? Matugen.primary : Matugen.outline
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
                                                        delegate: IconButton {
                                                            Layout.alignment: Qt.AlignVCenter
                                                            required property var modelData
                                                            source: root.windowAppId(modelData)
                                                            implicitWidth: Math.floor(Math.sqrt(parent.width * parent.height) / 3)
                                                            implicitHeight: implicitWidth
                                                            onContainsMouseChanged: {
                                                                if (containsMouse) {
                                                                    windowName.window = modelData;
                                                                } else if (windowName.window == modelData) {
                                                                    windowName.window = null;
                                                                }
                                                            }
                                                            onClicked: {
                                                                root.moveWindow(modelData.address, isOnFocusedWorkspace ? "special:special" : "" + Hyprland.focusedMonitor.activeWorkspace.id);
                                                            }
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
                                                id: workspaceNameText
                                                height: font.pixelSize * 2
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
                                    width: Globals.spacing
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    function moveWindow(windowAddress, workspace) {
        Hyprland.dispatch(`hl.dsp.window.move({
                workspace = '${workspace}',
                window = 'address:0x${windowAddress}',
                follow = false
            })`);
        console.log(windowAddress + " " + workspace);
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
