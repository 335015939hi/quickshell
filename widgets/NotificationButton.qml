import QtQuick
import qs

IconButton {
    id: root

    property PageStack pageStack: null

    icon: "notification-active"

    onClicked: {
        if (root.pageStack != null) {
            root.pageStack.pushPageView(nCenter);
        }
    }

    NotificationCenterPage {
        id: nCenter
    }
}
