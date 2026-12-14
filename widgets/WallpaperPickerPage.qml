import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import qs
import qs.services

PageView {
    id: root

    property PageStack pageStack: null

    property int cardsPerRow: 3
    property int cardHeight: 132

    readonly property int columnCount: Math.max(1, cardsPerRow)

    property var wallpapers: WallpaperService.listWallpapers()
    property string scanError: WallpaperService.wallpaperScanError

    property var grid: null

    function imageUrl(path) {
        return "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/");
    }

    function select(index) {
        if (index < 0 || index >= wallpapers.length)
            return;
        const path = wallpapers[index];
        WallpaperService.setWallpaper(path);
    }

    function focusGrid() {
        if (!root.grid)
            return;
        if (wallpapers.length && root.grid.currentIndex < 0)
            root.grid.currentIndex = 0;
        root.grid.forceActiveFocus();
        if (root.grid.currentIndex >= 0)
            root.grid.ensureIndexVisible(root.grid.currentIndex);
    }

    onWallpapersChanged: {
        if (!root.grid)
            return;
        if (!wallpapers.length) {
            root.grid.currentIndex = -1;
        } else if (root.grid.currentIndex < 0 || root.grid.currentIndex >= wallpapers.length) {
            root.grid.currentIndex = 0;
        }
    }

    title: "Wallpapers"
    configPage: WallpaperConfigPage {}
    component: Component {
        id: wallpaperView
        ColumnLayout {
            id: page
            Layout.fillHeight: true
            Layout.fillWidth: true
            spacing: Globals.spacing

            StackView.onActivated: {
                root.focusGrid();
            }

            ScrollView {
                id: scroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                focus: true
                property int currentIndex: -1
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                function ensureIndexVisible(index) {
                    if (index < 0 || index >= root.wallpapers.length)
                        return;

                    if (flick.height <= 0)
                        return;

                    const row = Math.floor(index / root.columnCount);

                    const stride = root.cardHeight + Globals.spacing;

                    const top = row * stride;
                    const bottom = top + root.cardHeight;

                    let targetY = flick.contentY;

                    if (top < targetY)
                        targetY = top;
                    else if (bottom > targetY + flick.height)
                        targetY = bottom - flick.height;

                    const maxY = Math.max(0, flick.contentHeight - flick.height);

                    flick.contentY = Math.max(0, Math.min(maxY, targetY));
                }

                Flickable {
                    id: flick
                    width: scroll.availableWidth
                    height: scroll.availableHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: gridLayout.implicitHeight

                    GridLayout {
                        id: gridLayout
                        x: 0
                        y: 0
                        width: flick.width
                        height: implicitHeight
                        columns: root.columnCount
                        columnSpacing: Globals.spacing
                        rowSpacing: Globals.spacing

                        Repeater {
                            model: root.wallpapers

                            delegate: Item {
                                id: card
                                required property string modelData
                                required property int index
                                height: root.cardHeight
                                width: (root.pageStack ? root.pageStack.width : 0) / root.columnCount - gridLayout.columnSpacing * (root.columnCount - 1) / 2

                                readonly property int radius: Math.min(width, height) / 4

                                Image {
                                    id: thumbnail
                                    anchors.fill: parent
                                    source: root.imageUrl(card.modelData)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    smooth: true
                                    //sourceSize: WallpaperService.maxWallpaperSourceSize //uncomment this for a little bit faster loading but much more RAM use
                                    sourceSize: Qt.size(Math.max(1, Math.ceil(width)), Math.max(1, root.cardHeight))
                                    visible: false
                                }

                                Rectangle {
                                    id: thumbnailMask
                                    anchors.fill: parent
                                    radius: card.radius
                                    color: "white"
                                    visible: false
                                    layer.enabled: true
                                }

                                MultiEffect {
                                    anchors.fill: parent
                                    source: thumbnail
                                    maskEnabled: true
                                    maskSource: thumbnailMask
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: card.radius
                                    color: "transparent"
                                    border.width: scroll.currentIndex === card.index ? 2 : 1
                                    border.color: scroll.currentIndex === card.index ? Matugen.primary : "transparent"
                                    Behavior on border.color {
                                        ColorAnimation {
                                            duration: Globals.animationTime
                                            easing.type: Easing.InOutCubic
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: {
                                            scroll.currentIndex = card.index;
                                        }
                                        onClicked: {
                                            scroll.currentIndex = card.index;
                                            scroll.forceActiveFocus();
                                            root.select(card.index);
                                        }
                                    }
                                }
                            }
                        }
                        Item {
                            height: Globals.spacing
                        }
                    }
                }

                Keys.onPressed: event => {
                    const count = root.wallpapers.length;

                    if (!count)
                        return;

                    let next = scroll.currentIndex < 0 ? 0 : scroll.currentIndex;

                    let handled = true;

                    const stride = root.cardHeight + Globals.spacing;

                    const rowsPerPage = Math.max(1, Math.floor(flick.height / stride));

                    switch (event.key) {
                    case Qt.Key_H:
                    case Qt.Key_Left:
                        next--;
                        break;
                    case Qt.Key_L:
                    case Qt.Key_Right:
                        next++;
                        break;
                    case Qt.Key_K:
                    case Qt.Key_Up:
                        next -= root.columnCount;
                        break;
                    case Qt.Key_J:
                    case Qt.Key_Down:
                        next += root.columnCount;
                        break;
                    case Qt.Key_Home:
                        next = 0;
                        break;
                    case Qt.Key_End:
                        next = count - 1;
                        break;
                    case Qt.Key_PageUp:
                        next -= root.columnCount * rowsPerPage;
                        break;
                    case Qt.Key_PageDown:
                        next += root.columnCount * rowsPerPage;
                        break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                    case Qt.Key_Space:
                        event.accepted = true;

                        scroll.currentIndex = next;
                        scroll.ensureIndexVisible(next);

                        root.select(next);
                        return;
                    default:
                        handled = false;
                        break;
                    }

                    if (!handled)
                        return;

                    event.accepted = true;

                    next = Math.max(0, Math.min(count - 1, next));

                    scroll.currentIndex = next;
                    scroll.ensureIndexVisible(next);
                }
            }

            Component.onCompleted: {
                root.grid = scroll;
            }
        }
    }
}
