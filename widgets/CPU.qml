import Quickshell
import QtQuick
import QtQuick.Layouts
import qs
import qs.services

ColumnLayout {
    id: root
    //average, per-core, per-core-vertical, graph, per-core-graph
    property int styleIndex: 2
    readonly property string style: root.availableStyles[root.styleIndex]
    property var availableStyles:["average","per-core","per-core-vertical"]
    spacing: 0
    HoverArea {
        Layout.fillWidth: true
        height: titleRow.height + 2 * Globals.spacing
        Text {
            id: titleRow
            anchors.centerIn: parent
            text: "CPU"
            color: Matugen.on_surface
        }
    }
    HoverArea {
        id: dataRoot
        Layout.fillWidth: true
        Layout.fillHeight: true
        Loader {
            height: dataRoot.height - 2 * Globals.spacing
            width: dataRoot.width - 2 * Globals.spacing
            anchors.centerIn: parent
            active: style == "average"
            visible: active
            sourceComponent: Component {
                ProgressBar {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    progress: 100 * CPUService.usage
                    start: 0
                    end: 10000
                    borderShowing: dataRoot.containsMouse
                }
            }
        }
        Loader {
            height: dataRoot.height - 2 * Globals.spacing
            width: dataRoot.width - 2 * Globals.spacing
            anchors.centerIn: parent
            active: style == "per-core"
            visible: active
            sourceComponent: Component {
                ColumnLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    Repeater {
                        model: CPUService.usagePerCore
                        ProgressBar {
                            required property var modelData
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            progress: 100 * modelData
                            start: 0
                            end: 10000
                            Behavior on progress {
                                NumberAnimation {
                                    duration: Math.min(Globals.animationTime, Globals.pollIntervalMs)
                                    easing.type: Easing.InOutCubic
                                }
                            }
                            borderShowing: dataRoot.containsMouse
                        }
                    }
                }
            }
        }
        Loader {
            height: dataRoot.height - 2 * Globals.spacing
            width: dataRoot.width - 2 * Globals.spacing
            anchors.centerIn: parent
            opacity: style == "per-core-vertical"?1:0
            active:opacity>0
            visible: opacity>0
            sourceComponent: Component {
                RowLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    Repeater {
                        model: CPUService.usagePerCore
                        ProgressBar {
                            required property var modelData
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            progress: 100 * modelData
                            start: 0
                            end: 10000
                            Behavior on progress {
                                NumberAnimation {
                                    duration: Math.min(Globals.animationTime, Globals.pollIntervalMs)
                                    easing.type: Easing.InOutCubic
                                }
                            }
                            borderShowing: dataRoot.containsMouse
                        }
                    }
                }
            }
        }
        onClicked:{
          styleIndex=(styleIndex+1)%availableStyles.length;
        }
    }
    Component.onCompleted: {
        CPUService.polling++;
    }
    Component.onDestruction: {
        CPUService.polling--;
    }
}
