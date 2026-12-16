import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "Wallpapers"

    component: Component {
        ScrollColumnLayout {
            id: lroot

            Rows.Header {
                text: "General"
            }

            Rows.Switch {
                Layout.fillWidth: true
                text: "Dark mode"
                checked: Globals.darkMode
                onToggle: Globals.darkMode = !Globals.darkMode
            }

            Rows.Input {
                Layout.fillWidth: true
                label: "Directory: "
                text: WallpaperService.wallpaperDirPath
                onAccepted: WallpaperService.wallpaperDirPath = text

                IconButton {
                    icon: "document-open-folder"
                    onClicked: WallpaperService.folderDialog.open()
                }
            }

            Rows.Input {
                Layout.fillWidth: true
                label: "Shuffle interval (seconds, 0 = off)"
                text: WallpaperService.shuffleIntervalSeconds + ""
                onAccepted: {
                    const seconds = Number(text);
                    if (!Number.isSafeInteger(seconds) || seconds < 0 || seconds > 2147483) {
                        text = WallpaperService.shuffleIntervalSeconds + "";
                        return;
                    }
                    WallpaperService.shuffleIntervalSeconds = seconds;
                }
            }
            Rows.Input {
                Layout.fillWidth: true
                label: "Shuffle interval on lock screen"
                text: WallpaperService.shuffleIntervalSecondsLockScreen + ""
                onAccepted: {
                    const seconds = Number(text);
                    if (!Number.isSafeInteger(seconds) || seconds < 0 || seconds > 2147483) {
                        text = WallpaperService.shuffleIntervalSecondsLockScreen + "";
                        return;
                    }
                    WallpaperService.shuffleIntervalSecondsLockScreen = seconds;
                }
            }

            Rows.Header {
                text: "Transitions"
            }
            Rows.ConditionalContainer {
                showing: WallpaperService.transitionType >= 0
                Text {
                    text: "Last transition: " + WallpaperService.transitionNames[WallpaperService.transitionType]
                    color: Matugen.on_surface
                }
            }

            Rows.Switch {
                Layout.fillWidth: true
                text: "Enable all transitions"
                checked: WallpaperService.enabledTransitionNames.length === WallpaperService.transitionCount
                onToggle: WallpaperService.setAllTransitionsEnabled(WallpaperService.enabledTransitionNames.length !== WallpaperService.transitionCount)
            }

            Repeater {
                model: WallpaperService.transitionCount

                delegate: Rows.Switch {
                    required property int index

                    Layout.fillWidth: true
                    text: WallpaperService.transitionNames[index]
                    checked: WallpaperService.isTransitionEnabled(index)
                    onToggle: WallpaperService.setTransitionEnabled(index, !WallpaperService.isTransitionEnabled(index))
                }
            }
        }
    }
}
