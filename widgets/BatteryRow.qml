import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs
import qs.rows as Rows
import qs.services

Rows.Row {
    id: root

    visible: BatteryService.present

    property PageStack pageStack: null
    Icon {

        icon: BatteryService.icon
    }
    Text {
        Layout.fillWidth: true
        text: "Battery: " + BatteryService.batteryText
        color: Matugen.on_surface
    }
    onClicked: {
        if (pageStack) {
            pageStack.pushPageView(batteryPage);
        }
    }
    BatteryPage {
        id: batteryPage
    }
    tooltip: BatteryService.batteryTextWithCharging
}
