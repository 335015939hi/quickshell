import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs

ScrollView {
    id: scrollView

    clip: true

    ScrollBar.vertical.policy: ScrollBar.AlwaysOff
    ScrollBar.horizontal.policy: ScrollBar.AsNeeded

    default property alias content: row.data

    Flickable {
        id: flick

        width: scrollView.availableWidth
        height: scrollView.availableHeight

        contentWidth: row.implicitWidth
        contentHeight: height

        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds

        RowLayout {
            id: row
            height: flick.height
            spacing: Globals.spacing
        }

        WheelHandler {
            target: null
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

            onWheel: event => {
                const px = event.pixelDelta;
                const angle = event.angleDelta;

                const delta = (px.x || px.y) ? (px.x || px.y) : (angle.x || angle.y) / 120 * 60;

                flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, flick.contentX - delta));

                event.accepted = true;
            }
        }
    }
}
