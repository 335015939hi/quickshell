import QtQuick
import qs
import qs.services

IconButton {
    id: root

    property PageStack pageStack: null

    icon: NotificationService.unreadCount > 0
          ? "notification-active"
          : NotificationService.activeCount > 0
            ? "notification-inactive"
            : "notifications-disabled"

    text: NotificationService.activeCount > 0 ? String(NotificationService.activeCount) : ""
    tooltip: NotificationService.unreadCount > 0
             ? NotificationService.unreadCount + " unread notifications"
             : NotificationService.activeCount > 0
               ? NotificationService.activeCount + " active notifications"
               : "Notifications"

    onClicked: {
        if (root.pageStack != null)
            root.pageStack.pushPageView(nCenter);
    }

    NotificationCenterPage {
        id: nCenter
    }
}
