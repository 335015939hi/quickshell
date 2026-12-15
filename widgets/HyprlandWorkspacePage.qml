//HyprlandWorkspacePage.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs
import qs.widgets.private as Private

PageView {
    id: root

    signal workspaceActivated
    signal windowActivated

    title: ""
    component: ColumnLayout {

        ScrollRowLayout {
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignHCenter
            Private.Windows {
                cellSize: parent.height
                iconSize: cellSize - Globals.spacing
                hoverColor: Matugen.primary_container_a
                windows: {
                    const ws = Hyprland.workspaces.values.find(w => w.name === "special:special");
                    if (!ws)
                        return [];
                    return ws.toplevels.values ?? [];
                }
                onClicked: {
                    const address = window.address;
                    if (!address)
                        return;
                    Hyprland.dispatch(`hl.dsp.window.move({
                        workspace = '${Hyprland.focusedMonitor.activeWorkspace.id}',
                        window = 'address:0x${address}',
                        follow = false
                    })`);
                }
                onEntered: root.title = window.title
                onExited: root.title = ""
            }
        }

        ScrollRowLayout {
            id: workspaces
            Layout.alignment: Qt.AlignHCenter
            height: parent.height * 3 / 4
            Repeater {
                model: Hyprland.workspaces.values.filter(w => {
                    return w.monitor && w.monitor == Hyprland.focusedMonitor && !w.name.startsWith("special:");
                })

                delegate: Private.Workspace {
                    required property var modelData
                    workspace: modelData
                    height: parent.height

                    onEntered: root.title = Qt.binding(() => {
                        return hoveringOverString;
                    })
                    onWindowActivated: root.windowActivated()
                    onWorkspaceActivated: root.workspaceActivated()
                }
            }
        }

        Component.onDestruction: {
            root.title = "";
        }
    }
}
