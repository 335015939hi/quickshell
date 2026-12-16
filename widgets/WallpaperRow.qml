import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.rows as Rows

Rows.Row {
    id: root

    required property PageStack pageStack

    property int cardsPerRow: 3
    property int cardHeight: 132

    Icon {
        icon: "viewimage-symbolic"
    }

    Text {
        text: "Wallpaper: " + WallpaperService.currentWallpaper.split(/[\\/]/).pop()
        color: Matugen.on_surface
        Layout.fillWidth: true
    }
    tooltip: "Set wallpaper"

    onClicked: {
        root.pageStack.pushPageView(wallpaperPickerPage);
    }

    WallpaperPickerPage {
        id: wallpaperPickerPage
        cardsPerRow: root.cardsPerRow
        cardHeight: root.cardHeight
    }
}
