import QtQuick
import QtQuick.Layouts
import qs
import qs.rows as Rows
import qs.services

Rows.Row {
    id: root
    property PageStack pageStack: null
    Icon {

        icon: NotificationService.unreadCount > 0 ? "notification-active" : NotificationService.activeCount > 0 ? "notification-inactive" : "notifications-disabled"
    }
    Text {
        text: "Notifications" + (NotificationService.activeCount > 0 ? ": " + NotificationService.activeCount : "")
        color: Matugen.on_surface
        Layout.fillWidth: true
    }
    tooltip: NotificationService.unreadCount > 0 ? NotificationService.unreadCount + " unread notifications" : NotificationService.activeCount > 0 ? NotificationService.activeCount + " active notifications" : "Notifications"

    onClicked: {
        if (root.pageStack != null)
            root.pageStack.pushPageView(nCenter);
    }

    NotificationCenterPage {
        id: nCenter
    }
}
