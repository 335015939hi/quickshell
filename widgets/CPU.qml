//CPU.qml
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
    property var availableStyles: ["average", "per-core", "per-core-vertical", "graph", "per-core-graph"]
    spacing: 0

    property int _update: 0
    Connections {
        target: CPUService
        function onUpdate() {
            root._update++;
        }
    }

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
            active: style === "average"
            visible: active
            sourceComponent: Component {
                ProgressBar {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    progress: 0 * root._update + CPUService.usage[0]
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
            active: style === "per-core"
            visible: active
            sourceComponent: Component {
                ColumnLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    Repeater {
                        model: CPUService.coreCount
                        ProgressBar {
                            required property int index
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            progress: 0 * root._update + CPUService.usagePerCore[index][0]
                            start: 0
                            end: 10000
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
            opacity: style === "per-core-vertical" ? 1 : 0
            active: opacity > 0
            visible: opacity > 0
            sourceComponent: Component {
                RowLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    Repeater {
                        model: CPUService.coreCount
                        ProgressBar {
                            required property int index
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            progress: 0 * root._update + CPUService.usagePerCore[index][0]
                            start: 0
                            end: 10000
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
            opacity: style === "graph" ? 1 : 0
            active: opacity > 0
            visible: opacity > 0
            sourceComponent: Component {
                Graph {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    series: {
                        root._update;
                        return [CPUService.usage];
                    }
                    minValue: 0
                    maxValue: 10000
                    labelScale: 1 / 100
                    unit: "%"
                }
            }
        }
        Loader {
            height: dataRoot.height - 2 * Globals.spacing
            width: dataRoot.width - 2 * Globals.spacing
            anchors.centerIn: parent
            opacity: style === "per-core-graph" ? 1 : 0
            active: opacity > 0
            visible: opacity > 0
            sourceComponent: Component {
                Graph {
                    id: perCoreGraph
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    series: CPUService.usagePerCore
                    minValue: 0
                    maxValue: 10000
                    labelScale: 1 / 100
                    unit: "%"
                    fillColors: new Array(CPUService.coreCount).fill(Matugen.primary_container_a)
                    lineColors: new Array(CPUService.coreCount).fill(Matugen.primary)

                    Connections {
                        target: CPUService
                        function onUpdate() {
                            perCoreGraph.refresh();
                        }
                    }
                }
            }
        }

        onClicked: {
            styleIndex = (styleIndex + 1) % availableStyles.length;
        }
    }
    Component.onCompleted: {
        CPUService.polling++;
    }
    Component.onDestruction: {
        CPUService.polling--;
    }
}
