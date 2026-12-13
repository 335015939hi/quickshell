import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "Caffeine"
    component: Component {
        ColumnLayout {
            id: lroot
            // Layout.fillHeight: true
            Layout.fillWidth: true
            Rows.Switch {
                Layout.fillWidth: true
                text: "Block laptop lid behavior"
                checked: IdleService.blockLidSwitch
                onToggle: function () {
                    IdleService.blockLidSwitch = !IdleService.blockLidSwitch;
                }
            }
            Rows.Switch {
                Layout.fillWidth: true
                text: "Block sleep"
                checked: IdleService.blockSleep
                onToggle: function () {
                    IdleService.blockSleep = !IdleService.blockSleep;
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }
    }
}
