pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Protocol.js" as Protocol

QtObject {
    id: root
    property int clients: 0
    property int panels: 0
    property bool offline: false
    property bool incompatible: false
    readonly property string statusKey: incompatible ? "incompatible" : "offline"
    property var sample: null
    property var top: null
    property var history: []
    readonly property int level: sample ? Math.max(...sample.alerts) : 0
    readonly property bool compact: mini.running

    function reset() {
        sample = null
        history = []
        top = null
    }
    property var provider: null
    property bool legacy: false
    property bool awaitingFrame: false

    function start() {
        if (!clients || stream.running) return
        provider = null
        offline = incompatible = false
        awaitingFrame = true
        stream.command = legacy ? ["vitals-blood", "--bar"] : ["vitals-blood-bar"]
        stream.running = true
        watchdog.restart()
        if (!legacy) fallback.restart()
    }
    function fail() {
        if (provider) provider.write("-\n")
        watchdog.stop()
        fallback.stop()
        provider = null
        reset()
        offline = clients > 0
        stream.running = false
    }
    function accept(line, source) {
        if (!clients || !source.running) return
        const shared = source !== stream
        if (shared && provider && provider !== source) return
        const data = Protocol.decode(line, () => {
            if (shared) return
            root.incompatible = true
            root.fail()
        })
        if (!data) return
        if (data.top !== undefined) {
            if (panels && (!shared || source === provider)) top = data.top
            return
        }
        if (sample && data.at <= sample.at) return
        if (shared) {
            if (!panels && sample && data.at - sample.at < 2000) return
            if (!provider && panels) source.write("+\n")
            provider = source
            stream.running = false
        } else if (awaitingFrame && panels) stream.write("+\n")
        awaitingFrame = false
        fallback.stop()
        if (sample && data.at - sample.at > 12500) history = []
        sample = data
        history = history.filter(p => data.at - p.at <= 60000).slice(-40).concat([data])
        watchdog.restart()
    }
    function launch() { full.running = true }
    function toggleCompact() { mini.running = !mini.running }

    onClientsChanged: {
        if (!clients) fail()
        else if (clients === 1) start()
    }
    onPanelsChanged: {
        if (!panels) top = null
        if (provider) provider.write(panels ? "+\n" : "-\n")
        else if (!awaitingFrame && stream.running) stream.write(panels ? "+\n" : "-\n")
    }
    // Older installations only have the combined executable.
    readonly property Timer fallback: Timer {
        interval: 500
        onTriggered: if (!stream.running && !root.provider && root.clients) {
            root.legacy = true
            root.start()
        }
    }
    readonly property Timer watchdog: Timer {
        interval: root.provider ? 6500 : 12500
        onTriggered: {
            if (root.provider) { root.provider.write("-\n"); root.reset(); root.start() }
            else root.fail()
        }
    }
    readonly property Process stream: Process {
        stdinEnabled: true
        stdout: SplitParser { onRead: line => root.accept(line, root.stream) }
        onExited: if (root.clients && !running && !root.provider && !root.incompatible) {
            if (!root.legacy && root.awaitingFrame) root.fallback.restart()
            else root.fail()
        }
    }
    component WindowProcess: Process {
        id: app
        stdinEnabled: true
        stdout: SplitParser { onRead: line => root.accept(line, app) }
        onExited: if (root.provider === app) root.start()
    }
    readonly property WindowProcess mini: WindowProcess {
        command: ["vitals-blood", "--compact", "--bar-output"]
    }
    readonly property WindowProcess full: WindowProcess {
        command: ["vitals-blood", "--full", "--bar-output"]
    }
}
