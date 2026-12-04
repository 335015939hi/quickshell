import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs

IconButton {
    id: root

    property string wallpaperDirectory: (Quickshell.env("HOME") || "") + "/Pictures/wallpapers"
    property int cardsPerRow: 3
    property int cardHeight: 132

    required property PageStack pageStack
    property CrossFadeText pageTitle: null

    readonly property int columnCount: Math.max(1, cardsPerRow)

    property var wallpapers: []
    property string scanError: ""

    property var grid: null

    icon: "viewimage-symbolic"
    tooltip: "Set wallpaper"

    function imageUrl(path) {
        return "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/");
    }

    function parseFiles(output) {
        const extensions = ["avif", "bmp", "gif", "jpeg", "jpg", "jxl", "png", "svg", "tif", "tiff", "webp"];
        const files = output.split("\n").map(path => path.replace(/\r$/, "")).filter(path => path.length > 0).filter(path => {
            const name = path.split("/").pop();
            const dot = name.lastIndexOf(".");
            return dot >= 0 && extensions.includes(name.slice(dot + 1).toLowerCase());
        });
        files.sort((a, b) => a.localeCompare(b, undefined, {
                numeric: true,
                sensitivity: "base"
            }));
        wallpapers = files;
        scanError = "";
    }

    function select(index) {
        if (index < 0 || index >= wallpapers.length)
            return;
        const path = wallpapers[index];
        Quickshell.execDetached(["qs", "ipc", "call", "wallpaper", "setAll", path]);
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

    Process {
        id: scanner
        command: ["find", "-L", root.wallpaperDirectory, "-maxdepth", "1", "-type", "f"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.parseFiles(text)
        }
        stderr: StdioCollector {
            onStreamFinished: root.scanError = text.trim()
        }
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

    onClicked: {
        root.pageStack.pushPageView(wallpaperPageView);
    }

    PageView {
        id: wallpaperPageView
        title: "Wallpapers"
        component: Component {
            id: wallpaperView
            ColumnLayout {
                id: page
                width: root.pageStack.width
                height: root.pageStack.height
                Layout.fillHeight: true
                spacing: Globals.spacing

                StackView.onActivated: {
                    root.focusGrid();
                }

                RowLayout {
                    Text {
                        text: "Dark mode"
                        Layout.fillWidth: true
                        color: Matugen.on_surface
                    }
                    ToggleSwitch {
                        checked: Globals.darkMode
                        onCheck: function () {
                            Globals.darkMode = !Globals.darkMode;
                        }
                    }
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
                                    width: root.pageStack.width / root.columnCount - gridLayout.columnSpacing * (root.columnCount - 1) / 2

                                    readonly property int radius: Math.min(width, height) / 4

                                    Image {
                                        id: thumbnail
                                        anchors.fill: parent
                                        source: root.imageUrl(card.modelData)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        smooth: true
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

                        if (event.key === Qt.Key_Escape) {
                            event.accepted = true;
                            root.pageStack.pop();
                            return;
                        }

                        if (!count)
                            return;

                        let next = scroll.currentIndex < 0 ? 0 : scroll.currentIndex;

                        let handled = true;

                        const stride = root.cardHeight + Globals.spacing;

                        const rowsPerPage = Math.max(1, Math.floor(flick.height / stride));

                        switch (event.key) {
                        case Qt.Key_Left:
                            next--;
                            break;
                        case Qt.Key_Right:
                            next++;
                            break;
                        case Qt.Key_Up:
                            next -= root.columnCount;
                            break;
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
}
