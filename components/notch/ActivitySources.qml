import QtQuick
import Quickshell.Services.Pipewire
import Iris

Item {
    id: root
    visible: false

    property bool ready: false
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property var micAudio: mic ? mic.audio : null

    Timer { interval: 1500; running: true; onTriggered: root.ready = true }

    PwObjectTracker { objects: [root.sink, root.mic] }

    Binding { target: ActivityManager; property: "dnd"; value: Hud.dndActive }

    function post(id, fields) {
        if (root.ready) ActivityManager.post(id, "system", fields)
    }

    function showVolume() {
        const a = root.sinkAudio
        if (!a) return
        root.post("volume", {
            title: a.muted ? "Muted" : "Volume",
            icon: a.muted ? "volume-muted" : "volume",
            value: a.muted ? 0 : a.volume,
            ttlMs: 1600,
            expandable: true
        })
    }

    Connections {
        target: root.sinkAudio
        function onVolumeChanged() { root.showVolume() }
        function onMutedChanged() { root.showVolume() }
    }

    Connections {
        target: Brightness
        function onLevelChanged() {
            root.post("brightness", {
                title: "Brightness",
                icon: "brightness",
                value: Brightness.level,
                ttlMs: 1600,
                expandable: true
            })
        }
    }

    Connections {
        target: root.micAudio
        function onMutedChanged() {
            const muted = root.micAudio.muted
            root.post("mic", {
                title: muted ? "Microphone muted" : "Microphone on",
                icon: muted ? "mic-muted" : "mic",
                ttlMs: 1800
            })
        }
    }

    Connections {
        target: Battery
        function onLow(percent) {
            root.post("battery", {
                title: "Low battery",
                subtitle: percent + "%",
                icon: "battery-low",
                value: percent / 100,
                ttlMs: 5000
            })
        }
        function onChargingChanged() {
            root.post("battery", {
                title: Battery.charging ? "Charging" : "On battery",
                subtitle: Battery.percent + "%",
                icon: Battery.charging ? "battery-charging" : "battery",
                value: Battery.percent / 100,
                ttlMs: 3000
            })
        }
    }

    Connections {
        target: Hud
        function onDndActiveChanged() {
            root.post("dnd", {
                title: Hud.dndActive ? "Do Not Disturb on" : "Do Not Disturb off",
                icon: "dnd",
                ttlMs: 1800
            })
        }
        function onCaffeineChanged() {
            root.post("caffeine", {
                title: Hud.caffeine ? "Caffeine on" : "Caffeine off",
                icon: "caffeine",
                ttlMs: 1800
            })
        }
    }
}
