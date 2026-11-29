import QtQuick
import Iris

Item {
    id: root

    property Item island
    property int hoverCount: 0
    readonly property bool hovering: hoverCount > 0

    Repeater {
        model: 2

        delegate: Item {
            id: slot
            required property int index
            readonly property var live: ActivityManager.bubbles[index] ?? null
            property var shown: ({})
            readonly property bool present: live !== null && index < ActivityManager.maxBubbles
            property real appear: present ? 1 : 0
            property bool held: false

            onLiveChanged: if (live) shown = live
            Behavior on appear { Spring {} }

            visible: appear > 0.01
            width: 34
            height: 34
            x: root.island.x + root.island.width + 8 + index * 42 - (1 - Math.min(1, appear)) * 30
            y: root.island.y + 1
            scale: Math.max(0, 0.3 + 0.7 * appear)
            opacity: Math.min(1, appear * 1.5)

            Rectangle {
                anchors.fill: parent
                radius: 17
                color: "black"
            }

            ActivityView {
                anchors.centerIn: parent
                presentation: "minimal"
                data: slot.shown
                ink: "white"
            }

            HoverHandler {
                onHoveredChanged: root.hoverCount += hovered ? 1 : -1
            }

            Timer {
                id: holdTimer
                interval: ActivityManager.holdMs
                onTriggered: {
                    slot.held = true
                    ActivityManager.expand(slot.shown.id)
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: { slot.held = false; holdTimer.restart() }
                onReleased: {
                    holdTimer.stop()
                    if (!slot.held) ActivityManager.activate(slot.shown.id)
                }
                onCanceled: holdTimer.stop()
            }
        }
    }
}
