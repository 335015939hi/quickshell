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

    function transitionTitle(name: string): string {
        const acronyms = {
            "3d": "3D",
            "rgb": "RGB"
        };

        return name.split("-").map(word => {
            const lower = word.toLowerCase();
            return acronyms[lower] || (lower.charAt(0).toUpperCase() + lower.slice(1));
        }).join(" ");
    }

    function transitionDescription(name: string): string {
        const descriptions = {
            "page-curl": "Peels the outgoing image away like a curled sheet of paper.",
            "camera-iris": "Opens a rotating seven-blade camera aperture to reveal the new image.",
            "cube-rotation": "Rotates the wallpaper as a cube face with perspective shading.",
            "rack-focus": "Blurs the outgoing image while the incoming image comes into focus.",
            "voronoi-fracture": "Reveals the new image through irregular, shifting polygon cells.",
            "pixel-sorting": "Stretches pixels into brightness-driven horizontal streaks.",
            "moire-interference": "Uses overlapping moving wave patterns to reveal the new image.",
            "gravity": "Drops the outgoing wallpaper in staggered vertical strips.",
            "page-fold": "Folds the outgoing image along a diagonal crease.",
            "glassy-refraction": "Distorts both images through a moving refractive glass-like surface.",
            "origami": "Unfolds staggered triangular paper facets with shaded creases.",
            "risograph": "Reprints the image in offset cyan, magenta, yellow and black halftone layers.",
            "blueprint": "Turns the old image into technical line art, then drafts in the new image.",
            "sand-erosion": "Uses a wind-driven granular front to erode the old image away."
        };

        return descriptions[name] || "";
    }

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
                    if (!Number.isSafeInteger(seconds) || seconds < 0 || seconds > 86400) {
                        text = WallpaperService.shuffleIntervalSeconds + "";
                        return;
                    }
                    WallpaperService.shuffleIntervalSeconds = seconds;
                }
            }

            Rows.Header {
                text: "Transitions"
            }

            Rows.Switch {
                Layout.fillWidth: true
                text: "Enable all transitions"
                checked: WallpaperService.enabledTransitionNames.length === WallpaperService.transitionCount
                onToggle: WallpaperService.setAllTransitionsEnabled(
                    WallpaperService.enabledTransitionNames.length !== WallpaperService.transitionCount
                )
            }

            Text {
                Layout.fillWidth: true
                text: WallpaperService.enabledTransitionNames.length + " of "
                    + WallpaperService.transitionCount
                    + " enabled. One enabled transition is chosen at random when the wallpaper changes."
                color: Matugen.on_surface
                opacity: 0.72
                wrapMode: Text.WordWrap
            }

            Rows.Header {
                text: "Built-in transitions"
            }

            Repeater {
                model: WallpaperService.builtInTransitionCount

                delegate: Rows.Switch {
                    required property int index

                    Layout.fillWidth: true
                    text: root.transitionTitle(WallpaperService.transitionNames[index])
                    checked: WallpaperService.isTransitionEnabled(index)
                    onToggle: WallpaperService.setTransitionEnabled(index, !WallpaperService.isTransitionEnabled(index))
                }
            }

            Rows.Header {
                text: "Shader transitions"
            }

            Text {
                Layout.fillWidth: true
                text: "GPU effects compiled on demand. The first use of a new or changed shader may take a moment."
                color: Matugen.on_surface
                opacity: 0.72
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: WallpaperService.transitionCount - WallpaperService.builtInTransitionCount

                delegate: ColumnLayout {
                    id: transitionEntry

                    required property int index

                    readonly property int transitionId: WallpaperService.builtInTransitionCount + index
                    readonly property string transitionName: WallpaperService.transitionNames[transitionId]
                    readonly property string description: root.transitionDescription(transitionName)

                    Layout.fillWidth: true
                    spacing: 2

                    Rows.Switch {
                        Layout.fillWidth: true
                        text: root.transitionTitle(transitionEntry.transitionName)
                        checked: WallpaperService.isTransitionEnabled(transitionEntry.transitionId)
                        onToggle: WallpaperService.setTransitionEnabled(
                            transitionEntry.transitionId,
                            !WallpaperService.isTransitionEnabled(transitionEntry.transitionId)
                        )
                    }

                    Text {
                        visible: transitionEntry.description.length > 0
                        Layout.fillWidth: true
                        Layout.leftMargin: Globals.spacing * 2
                        text: transitionEntry.description
                        color: Matugen.on_surface
                        opacity: 0.72
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
