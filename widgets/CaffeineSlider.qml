//CaffeineWidget.qml

import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import qs
import qs.services

ColumnLayout {
    id: root

    property PageStack pageStack: null

    RowLayout {
        Layout.fillWidth: true
        IconButton {
            id: icon
            icon: CaffeineService.enabled ? "system-suspend-inhibited" : "system-suspend-uninhibited"
            onClicked: {
                if (root.pageStack) {
                    pageStack.pushPageView(caffeinePage);
                }
            }
        }
        ToggleSwitch {
            checked: CaffeineService.enabled
            onCheck: function () {
                CaffeineService.enabled = !CaffeineService.enabled;
            }
        }
        Item {
            width: Globals.spacing
        }
        Slider {
            Layout.fillWidth: true
            height: icon.height / 2
            start: 0
            end: CaffeineService.availableTimes.length
            progress: CaffeineService.lastTimeIndex + 1
            changeValue: function (v) {
                CaffeineService.lastTimeIndex = v - 1;
                root.setCaffeineTime();
            }
        }
    }
    Connections {
        target: CaffeineService
        function onEnabledChanged() {
            if (CaffeineService.enabled) {
                if (CaffeineService.lastTimeIndex < 0) {
                    CaffeineService.lastTimeIndex = 0;
                }
                root.setCaffeineTime();
            }
        }
    }

    function setCaffeineTime() {
        let index = CaffeineService.lastTimeIndex;
        if (index < 0) {
            CaffeineService.enabled = false;
            return;
        }
        let time = CaffeineService.availableTimes[index];
        if (!CaffeineService.enabled)
            CaffeineService.enabled = true;
        if (time < 0) {
            time = null;
        } else {
            time = Date.now() + (time * 1000);
        }
        CaffeineService.timeTarget = time;
        text.refresh();
    }
    RowLayout {
        Item {
            width: icon.width
        }
        Rectangle {
            Layout.fillWidth: true
            height: CaffeineService.enabled ? text.height + Globals.spacing : 0
            clip: true
            color: "transparent"
            CrossFadeText {
                id: text
                anchors.verticalCenter: parent.verticalCenter
                property int timeLeft: 0
                color: Matugen.on_surface
                function refresh() {
                    text.timeLeft = CaffeineService.getSecondsLeft();
                    let minutes = Math.floor(text.timeLeft / 60);
                    let hours = Math.floor(text.timeLeft / 3600);
                    let t = "Caffeine: ";
                    if (hours > 1) {
                        t += hours + " hours left";
                    } else if (minutes > 1) {
                        t += minutes + " minutes left";
                    } else if (text.timeLeft < 0) {
                        t += "infinity";
                    } else {
                        t += text.timeLeft + " seconds left";
                    }
                    text.text = t;
                }
                Timer {
                    running: CaffeineService.enabled
                    interval: text.timeLeft < 120 ? 1000 : 10000
                    repeat: true
                    onTriggered: {
                        text.refresh();
                    }
                }
                Component.onCompleted: {
                    text.refresh();
                }
            }
            Behavior on height {
                NumberAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }
        }
    }

    CaffeinePage {
        id: caffeinePage
    }
}
