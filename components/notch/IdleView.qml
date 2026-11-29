import QtQuick
import QtQuick.Layouts
import Quickshell
import Iris
import "widgets"

Item {
    id: root

    property bool hovered: false
    property color ink: "white"

    implicitWidth: hovered ? full.implicitWidth : small.implicitWidth
    implicitHeight: 30

    SystemClock {
        id: clock
        precision: Config.data.notch.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    RollText {
        id: small
        anchors.centerIn: parent
        opacity: root.hovered ? 0 : 1
        visible: opacity > 0.01
        roll: Config.data.notch.clockRoll
        color: root.ink
        font.family: Config.data.appearance.font
        font.pixelSize: 12
        font.weight: Font.Medium
        text: Qt.formatDateTime(clock.date, Config.data.notch.clock24h
                  ? (Config.data.notch.showSeconds ? "HH:mm:ss" : "HH:mm")
                  : (Config.data.notch.showSeconds ? "h:mm:ss AP" : "h:mm AP"))
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }

    RowLayout {
        id: full
        anchors.centerIn: parent
        spacing: 12
        opacity: root.hovered ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 160 } }

        Clock {}
        Workspace {}
        StatusIndicators {}
    }
}
