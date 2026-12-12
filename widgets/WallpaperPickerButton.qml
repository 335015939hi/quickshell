import QtQuick
import Quickshell
import qs

IconButton {
    id: root

    required property PageStack pageStack

    property int cardsPerRow: 3
    property int cardHeight: 132

    icon: "viewimage-symbolic"
    tooltip: "Set wallpaper"

    onClicked: {
        root.pageStack.pushPageView(wallpaperPickerPage);
    }

    WallpaperPickerPage {
        id: wallpaperPickerPage

        navigationStack: root.pageStack
        cardsPerRow: root.cardsPerRow
        cardHeight: root.cardHeight
    }
}
