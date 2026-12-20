import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "Idle"
    component: Component {
        ColumnLayout {
            id: lroot

            Layout.fillWidth: true

            Rows.Header {
                text: "Idle actions timeout (seconds)"
            }
            Rows.Input {
                label: "Display off"
                text: IdleService.idleDisplayoffS + ""
                onAccepted: {
                    let n = Number(text);
                    if (!Number.isSafeInteger(n) || n < 0 || n > 100000) {
                        text = IdleService.idleDisplayoffS + "";
                        return;
                    }
                    IdleService.idleDisplayoffS = n;
                }
            }
            Rows.Input {
                label: "Lock screen"
                text: IdleService.idleLockS + ""
                onAccepted: {
                    let n = Number(text);
                    if (!Number.isSafeInteger(n) || n < 0 || n > 100000) {
                        text = IdleService.idleLockS + "";
                        return;
                    }
                    IdleService.idleLockS = n;
                }
            }
            Rows.Input {
                label: "Sleep"
                text: IdleService.idleSleepS + ""
                onAccepted: {
                    let n = Number(text);
                    if (!Number.isSafeInteger(n) || n < 0 || n > 100000) {
                        text = IdleService.idleSleepS + "";
                        return;
                    }
                    IdleService.idleSleepS = n;
                }
            }
            Rows.Switch {
                text: "Lock before sleep"
                checked: IdleService.lockWhenSleep
                onToggle: IdleService.lockWhenSleep = !IdleService.lockWhenSleep
            }

            Rows.Header {
                text: "Idle actions timeout (locked) (seconds)"
            }
            Rows.Input {
                label: "Display off"
                text: IdleService.idleDisplayoffWhenLockedS + ""
                onAccepted: {
                    let n = Number(text);
                    if (!Number.isSafeInteger(n) || n < 0 || n > 100000) {
                        text = IdleService.idleDisplayoffWhenLockedS + "";
                        return;
                    }
                    IdleService.idleDisplayoffWhenLockedS = n;
                }
            }
            Rows.Input {
                label: "Sleep"
                text: IdleService.idleSleepWhenLockedS + ""
                onAccepted: {
                    let n = Number(text);
                    if (!Number.isSafeInteger(n) || n < 0 || n > 100000) {
                        text = IdleService.idleSleepWhenLockedS + "";
                        return;
                    }
                    IdleService.idleSleepWhenLockedS = n;
                }
            }

            Rows.Header {
                text: "Caffeine"
            }
            Rows.Switch {
                Layout.fillWidth: true
                text: "Block laptop lid behavior"
                checked: IdleService.blockLidSwitch
                onToggle: function () {
                    IdleService.blockLidSwitch = !IdleService.blockLidSwitch;
                }
            }
            Rows.Switch {
                Layout.fillWidth: true
                text: "Block sleep"
                checked: IdleService.blockSleep
                onToggle: function () {
                    IdleService.blockSleep = !IdleService.blockSleep;
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }
    }
}
