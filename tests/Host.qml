import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
ShellRoot {
    id: root
    property var widget
    property var peer
    QtObject {
        id: hostBar
        property bool vertical: false
        property int barSize: Style.bar.sizeHorizontal
        property string fontFamily: Style.font.family
        property string position: "top"
        property bool foregroundAnimationEnabled: false
        property color barForeground: Commons.Color.foreground
        property color urgent: Commons.Color.urgent
        property var activePopout
        function requestPopout(item) { activePopout = item }
        function releasePopout(item) { activePopout = null }
        function hideTooltip(item) {}
        function showTooltip(item,text) {}
    }
    PanelWindow {
        id: host
        anchors { top: true; left: true; right: true }
        implicitHeight: hostBar.barSize
        color: Commons.Color.background
        Item { id: slot; anchors.fill: parent }
        WidgetButton { text: "Omarchy"; bar: hostBar; anchors.left: parent.left }
    }
    function makeWidget() {
        const w = Qt.createComponent(Quickshell.env("VITALS_WIDGET"))
        if (w.status !== Component.Ready) { console.log(w.errorString());return null }
        const it = w.createObject(slot,{bar:hostBar,height:hostBar.barSize})
        it.anchors.right=slot.right
        return it
    }
    IpcHandler {
        target: "test"
        function load(): void {root.widget = root.makeWidget()}
        function second(): void {root.peer = root.makeWidget()}
        function remove(): void {root.widget.destroy()}
        function config(): void {root.widget.settings = {icons:false,graphs:true}}
        function toggle(): void {console.log("TOGGLE", Date.now());root.widget.activate(Qt.LeftButton)}
        function full(): void {root.widget.activate(Qt.RightButton)}
        function compact(): void {root.widget.activate(Qt.MiddleButton)}
    }
}
