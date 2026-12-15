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
    slideHeight: 300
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
            PageStack {
                id: stack
                anchors.fill: parent
                initialPageView: HyprlandWorkspacePage {
                    onWindowActivated: root.expanded = false
                    onWorkspaceActivated: root.expanded = false
                }
                onExit: root.expanded = false
            }
        }
    }
}
