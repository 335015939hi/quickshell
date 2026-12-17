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

    property int cPULastIndex: 0
    readonly property var cPUStyles: ["average", "per-core-vertical", "graph", "per-core-graph"]
    property int rAMLastIndex: 0
    readonly property var rAMStyles: ["bar", "graph"]

    Loader {
        height: parent.height
        width: parent.width - 2 * Globals.spacing
        anchors.centerIn: parent

        active: !root.fullyHidden || root.expanded || root.preparing
        sourceComponent: Component {
            PageStack {
                id: stack
                anchors.fill: parent
                onBusyChanged: {
                    root.suspendAutoHide = stack.busy;
                }
                onExit: root.expanded = false
                initialPageView: defaultPageView
                PageView {
                    id: defaultPageView
                    component: Component {
                        RowLayout {
                            id: defaultPage
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            CPU {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                pageStack: stack
                                styleIndex: root.cPULastIndex
                                availableStyles: root.cPUStyles
                                onStyleIndexChanged: {
                                    root.cPULastIndex = styleIndex;
                                }
                            }
                            RAM {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                styleIndex: root.rAMLastIndex
                                availableStyles: root.rAMStyles
                                onStyleIndexChanged: {
                                    root.rAMLastIndex = styleIndex;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
