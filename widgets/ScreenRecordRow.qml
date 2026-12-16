import Quickshell
import QtQuick
import QtQuick.Layouts
import qs
import qs.rows as Rows
import qs.services

Rows.Row {
    id: root

    property PageStack pageStack: null

    Icon {
        icon: ScreenRecordService.active ? "camera-on" : "camera-off"
    }
    Text {
        color: ScreenRecordService.active ? Matugen.primary : Matugen.on_surface
        text: ScreenRecordService.active ? "Recording screen active" : "Screen Record"
        Layout.fillWidth: true
    }
    ToggleSwitch {
        checked: ScreenRecordService.active
        onCheck: {
            if (ScreenRecordService.active) {
                ScreenRecordService.stop();
            } else {
                ScreenRecordService.start();
            }
        }
    }

    onClicked: {
        if (root.pageStack) {
            root.pageStack.pushPageView(recordPage);
        }
    }
    ScreenRecordPage {
        id: recordPage
    }
}
