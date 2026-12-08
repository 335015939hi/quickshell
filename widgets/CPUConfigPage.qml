//CPUConfigPage.qml
import Quickshell
import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import QtQuick.Controls
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "CPU"
    component: Component {
        ScrollView {
            ColumnLayout {
                width: parent.width
                Rows.Switch {
                    Layout.fillWidth: true
                    text: "Enable background polling"
                    checked: CPUService.backgroundPolling
                    onToggle: {
                        CPUService.backgroundPolling = !CPUService.backgroundPolling;
                    }
                }
            }
        }
    }
}
