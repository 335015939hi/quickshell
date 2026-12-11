//PageContents.qml
import QtQuick
import qs
import qs.services

Image {
    id: imageB

    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    cache: true
    smooth: true

    sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
    source: WallpaperService.currentWallpaper
}
