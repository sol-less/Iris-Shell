import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import M3Shapes
import Iris
import "../overlay"

Item {
    id: root

    property var data: ({})
    property string presentation: "compact"
    property color ink: "white"

    readonly property string icon: data.icon ?? ""
    readonly property bool isVolume: icon === "volume" || icon === "volume-muted"
    readonly property bool isLevel: isVolume || icon === "brightness"
    readonly property real level: Math.max(0, data.value ?? 0)
    readonly property string label: (data.title ?? "") + ((data.subtitle ?? "") !== "" ? "  " + data.subtitle : "")
    readonly property string fontFamily: Config.data.appearance.font
    readonly property color tint: icon === "mic-muted" || icon === "battery-low" ? Theme.error
                                : icon === "battery-charging" ? "#57d36b"
                                : icon === "dnd" || icon === "caffeine" ? Theme.tertiary
                                : Theme.primary

    function setLevel(r) {
        const v = Math.max(0, Math.min(1, r))
        if (root.isVolume) {
            const a = Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
            if (a) {
                if (a.muted && v > 0) a.muted = false
                a.volume = v
            }
        } else {
            Brightness.setLevel(v)
        }
    }

    component Glyph: Item {
        id: g
        property string icon: ""
        property real level: 0
        property color ink: "white"
        property color tint: "white"
        readonly property bool drawn: icon === "volume" || icon === "volume-muted" || icon === "brightness"
        readonly property string symbol: icon === "mic" || icon === "mic-muted" ? "M"
                                       : icon === "dnd" ? "D"
                                       : icon === "caffeine" ? "C"
                                       : icon === "battery-charging" ? "+"
                                       : icon === "battery-low" ? "!"
                                       : "%"

        implicitWidth: 22
        implicitHeight: 22

        OsdIcon {
            visible: g.drawn
            anchors.centerIn: parent
            kind: g.icon === "brightness" ? "brightness" : "volume"
            level: g.level
            muted: g.icon === "volume-muted"
            color: g.ink
            scale: 1.15
        }

        MaterialShape {
            visible: !g.drawn
            anchors.centerIn: parent
            implicitSize: 22
            shape: g.icon === "mic" || g.icon === "mic-muted" ? MaterialShape.Square
                 : g.icon === "dnd" ? MaterialShape.Cookie6Sided
                 : g.icon === "caffeine" ? MaterialShape.Sunny
                 : MaterialShape.Circle
            color: g.tint

            Text {
                anchors.centerIn: parent
                text: g.symbol
                color: "black"
                font.pixelSize: 12
                font.weight: Font.Bold
            }
        }
    }

    implicitWidth: loader.item ? loader.item.implicitWidth : 0
    implicitHeight: loader.item ? loader.item.implicitHeight : 0

    Component {
        id: compactC

        RowLayout {
            spacing: 10

            Glyph { icon: root.icon; level: root.level; ink: root.ink; tint: root.tint }

            WavyBar {
                visible: root.isLevel
                Layout.preferredWidth: 96
                Layout.preferredHeight: 14
                value: Math.min(1, root.level)
                thickness: 4
                gap: 3
                wavelength: 18
                amplitude: 2.5
                running: root.isLevel && root.visible
                color: root.ink
                handleColor: root.ink
                trackColor: Qt.alpha(root.ink, 0.25)
            }

            Text {
                Layout.preferredWidth: root.isLevel ? 38 : -1
                horizontalAlignment: root.isLevel ? Text.AlignRight : Text.AlignLeft
                text: root.isLevel ? Math.round(root.level * 100) + "%" : root.label
                color: root.ink
                font.family: root.fontFamily
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }
    }

    Component {
        id: minimalC

        Glyph { icon: root.icon; level: root.level; ink: root.ink; tint: root.tint }
    }

    Component {
        id: expandedC

        RowLayout {
            spacing: 14

            Glyph { icon: root.icon; level: root.level; ink: root.ink; tint: root.tint }

            WavyBar {
                Layout.preferredWidth: 240
                Layout.preferredHeight: 22
                value: Math.min(1, root.level)
                thickness: 6
                gap: 4
                wavelength: 24
                amplitude: 4
                running: root.visible
                color: Theme.primary
                handleColor: Theme.primary
                trackColor: Theme.secondaryContainer

                MouseArea {
                    anchors.fill: parent
                    onPressed: (m) => root.setLevel(m.x / width)
                    onPositionChanged: (m) => { if (pressed) root.setLevel(m.x / width) }
                }
            }

            Text {
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
                text: Math.round(root.level * 100) + "%"
                color: root.ink
                font.family: root.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
        }
    }

    Loader {
        id: loader
        sourceComponent: root.presentation === "minimal" ? minimalC
                       : root.presentation === "expanded" ? expandedC : compactC
    }
}
