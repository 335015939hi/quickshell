import qs
import Quickshell
import QtQuick
import QtQuick.Layouts

HoverArea {
    id: root
    implicitWidth: width
    implicitHeight: height

    //average, per-core, per-core-vertical, graph, per-core-graph
    property string style: "per-core-vertical"

    ColumnLayout {
        id: column
        anchors.fill: parent
        spacing: Globals.spacing
        RowLayout {
            Item {
                Layout.fillWidth: true
            }
            Text {
                text: "CPU"
                color: Matugen.on_surface
            }
            Item {
                Layout.fillWidth: true
            }
        }
        Loader {
            Layout.fillHeight: true
            Layout.fillWidth: true
            active: style == "average"
            sourceComponent: Component {
                ProgressBar {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    progress: 100 * Globals.cpuUsagePercent
                    start: 0
                    end: 10000
                    borderShowing: root.containsMouse
                }
            }
        }
        Loader {
            Layout.fillHeight: true
            Layout.fillWidth: true
            active: style == "per-core"
            sourceComponent: Component {
                ColumnLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    Repeater {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        model: Globals.cpuUsagePercentPerCore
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
                            borderShowing: root.containsMouse
                        }
                    }
                }
            }
        }
        Loader {
            Layout.fillHeight: true
            Layout.fillWidth: true
            active: style == "per-core-vertical"
            sourceComponent: Component {
                RowLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    Repeater {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        model: Globals.cpuUsagePercentPerCore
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
                            borderShowing: root.containsMouse
                        }
                    }
                }
            }
        }
    }
    Component.onCompleted: {
        Globals.cpuPolling++;
    }
    Component.onDestruction: {
        Globals.cpuPolling--;
    }
}
