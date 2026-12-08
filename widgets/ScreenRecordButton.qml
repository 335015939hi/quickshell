import Quickshell
import QtQuick
import qs
import qs.services

Column {
    id: root

    property PageStack pageStack: null

    IconButton {
        anchors.horizontalCenter: parent.horizontalCenter
        icon: ScreenRecordService.active ? "camera-on" : "camera-off"
        onClicked: {
            if (root.pageStack) {
                root.pageStack.pushPageView(recordPage);
            }
        }
    }
    ToggleSwitch {
        anchors.horizontalCenter: parent.horizontalCenter
        checked: ScreenRecordService.active
        onCheck: function () {
            if (ScreenRecordService.active) {
                ScreenRecordService.stop();
            } else {
                ScreenRecordService.start();
            }
        }
    }

    ScreenRecordPage {
        id: recordPage
    }
}
