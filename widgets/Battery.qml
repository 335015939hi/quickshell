// Battery.qml
// Bar widget for the laptop battery. Hidden entirely on machines without
// a primary battery (e.g. desktops) — `UPower.displayDevice.isPresent`
// is `false` when no battery hardware is attached, and the widget
// collapses to width 0 in that case.
//
// Visual: 5-tier Font Awesome battery glyph + percentage. A small bolt
// overlay marks the charging state. Tooltip shows time-to-full /
// time-to-empty in human-readable form.

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs
import qs.services

IconButton {
    id: root

    property PageStack pageStack: null

    property bool showText: true

    visible: BatteryService.present

    icon: BatteryService.icon
    tooltip: BatteryService.batteryTextWithCharging
    text: showText ? BatteryService.batteryText : ""
    textColor: Matugen.on_surface

    onClicked: {
        if (pageStack) {
            pageStack.pushPageView(batteryPage);
        }
    }
    BatteryPage {
        id: batteryPage
    }
}
