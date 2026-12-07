//CPUConfigPage.qml
import Quickshell
import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import QtQuick.Controls
import qs
import qs.services

PageView {
    id: root
    title: "CPU"
    component: Component {
        ScrollView {
            ColumnLayout {
                width: parent.width
                HoverArea {
                    width: parent.width
                    height: backgroundPollRow.height + 2 * Globals.spacing
                    RowLayout {
                        id: backgroundPollRow
                        width: parent.width - 2 * Globals.spacing
                        anchors.centerIn: parent
                        Text {
                            text: "Enable background polling"
                            Layout.fillWidth: true
                            color: Matugen.on_surface
                        }
                        ToggleSwitch {
                            checked: CPUService.backgroundPolling
                            onCheck: () => {
                                CPUService.backgroundPolling = !CPUService.backgroundPolling;
                            }
                        }
                    }
                    onClicked: {
                        CPUService.backgroundPolling = !CPUService.backgroundPolling;
                    }
                }
            }
        }
    }
}
