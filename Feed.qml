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
    function start() {
        if (!clients || stream.running) return
        reset()
        offline = false
        incompatible = false
        stream.running = true
        watchdog.restart()
    }
    function fail() {
        watchdog.stop()
        reset()
        offline = clients > 0
        stream.running = false
    }
    function accept(line) {
        if (!stream.running || !clients) return
        const data = Protocol.decode(line, () => {
            root.incompatible = true
            root.fail()
        })
        if (!data) return
        if (data.top !== undefined) {
            if (panels) top = data.top
            return
        }
        if (sample && data.at <= sample.at) return
        if (!sample && panels) stream.write("+\n")
        if (sample && data.at - sample.at > 6500) history = []
        sample = data
        history = history.filter(p => data.at - p.at <= 60000).slice(-40).concat([data])
        watchdog.restart()
    }
    function launch() { Quickshell.execDetached(["vitals-blood", "--full"]) }
    function toggleCompact() { mini.running = !mini.running }

    onClientsChanged: {
        if (!clients) fail()
        else if (clients === 1) start()
    }
    onPanelsChanged: {
        if (!panels) top = null
        if (sample && stream.running) stream.write(panels ? "+\n" : "-\n")
    }
    readonly property Timer watchdog: Timer {
        interval: 8500
        onTriggered: root.fail()
    }
    readonly property Process stream: Process {
        command: ["vitals-blood", "--bar"]
        stdinEnabled: true
        stdout: SplitParser { onRead: line => root.accept(line) }
        onExited: if (root.clients && !running) root.fail()
    }
    readonly property Process mini: Process {
        command: ["vitals-blood", "--compact"]
    }
}
