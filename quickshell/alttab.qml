// Windows-style Alt+Tab switcher (all workspaces), driven by Hyprland keybinds:
//   qs -c alttab ipc call sw next | prev | accept | cancel
// Hyprland (custom/keybinds.lua) holds the keys: Alt+Tab -> next (and enters the
// "alttab" submap), Tab/Shift+Tab inside it -> next/prev, releasing Alt -> accept.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: root

    property bool shown: false
    property int sel: 0
    property var wins: []          // [{address, title, cls, ws, toplevel}] most recent first

    function norm(a) { a = String(a || ""); return a.startsWith("0x") ? a.slice(2) : a }

    function toplevelFor(addr) {
        const vals = Hyprland.toplevels.values
        for (let i = 0; i < vals.length; i++)
            if (norm(vals[i].address) === norm(addr)) return vals[i]
        return null
    }

    function step(d) {
        if (wins.length === 0) return
        sel = (sel + d + wins.length) % wins.length
    }

    function next() {
        if (!shown) {
            if (Date.now() - earlyAcceptAt < 600) { pendingAccept = true; earlyAcceptAt = 0 }
            pendingStep = 1
            if (!lister.running) lister.running = true
            return
        }
        step(1)
    }
    function prev() {
        if (!shown) {
            if (Date.now() - earlyAcceptAt < 600) { pendingAccept = true; earlyAcceptAt = 0 }
            pendingStep = -1
            if (!lister.running) lister.running = true
            return
        }
        step(-1)
    }
    // Called by Hyprland (Alt released) and by this window's own key handler, whichever
    // comes first; the second finds nothing open and does nothing.
    function accept(listReady) {
        if (!listReady && lister.running) { pendingAccept = true; return }
        if (!shown) {
            // Alt+Tab tapped very fast: "accept" can beat "next" across two exec_cmd calls.
            earlyAcceptAt = Date.now()
            return
        }
        const w = wins[sel]
        hide()
        if (w) Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + w.address + "\" })")
    }
    function hide() {
        const was = shown
        shown = false; wins = []; sel = 0; pendingAccept = false; earlyAcceptAt = 0
        if (was) Hyprland.dispatch("hl.dsp.submap(\"reset\")")
    }

    property int pendingStep: 0
    property bool pendingAccept: false
    property double earlyAcceptAt: 0

    Process {
        id: lister
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let cs = []
                try { cs = JSON.parse(text) } catch (e) { cs = [] }
                cs = cs.filter(c => c.mapped && c.workspace && c.workspace.id > 0)
                cs.sort((a, b) => a.focusHistoryID - b.focusHistoryID)
                root.wins = cs.map(c => ({
                    address: c.address,
                    title: c.title || c["class"],
                    cls: c["class"] || "",
                    ws: c.workspace.id,
                    toplevel: root.toplevelFor(c.address)
                }))
                if (root.wins.length === 0) { root.hide(); return }
                root.sel = root.wins.length > 1 ? (root.pendingStep < 0 ? root.wins.length - 1 : 1) : 0
                root.pendingStep = 0
                root.shown = true
                // Pass listReady=true: lister.running can still be true inside onStreamFinished.
                if (root.pendingAccept) root.accept(true)
            }
        }
    }

    IpcHandler {
        target: "sw"
        function next(): void { root.next() }
        function prev(): void { root.prev() }
        function accept(): void { root.accept() }
        function cancel(): void { root.hide() }
    }

    function iconFor(cls) {
        const e = DesktopEntries.heuristicLookup(cls)
        const name = (e && e.icon) ? e.icon : cls.toLowerCase()
        return Quickshell.iconPath(name, "application-x-executable")
    }

    PanelWindow {
        id: win
        visible: root.shown
        screen: {
            const n = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
            for (const s of Quickshell.screens) if (s.name === n) return s
            return Quickshell.screens[0]
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "alttab"
        // Takes the keyboard while open so letting go of Alt reaches it even if
        // Hyprland's release bind does not fire.
        WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property int tileW: 260
        readonly property int tileH: 190
        readonly property int perRow: Math.max(1, Math.min(root.wins.length, Math.floor((screen.width * 0.9 - 40) / (tileW + 12))))
        implicitWidth: perRow * (tileW + 12) - 12 + 40
        implicitHeight: Math.ceil(root.wins.length / perRow) * (tileH + 12) - 12 + 40 + 30

        Item {
            id: keys
            focus: true
            Keys.onReleased: event => {
                if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr || event.key === Qt.Key_Meta)
                    root.accept()
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) root.hide()
                else if (event.key === Qt.Key_Backtab) root.step(-1)
                else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right) root.step(1)
                else if (event.key === Qt.Key_Left) root.step(-1)
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.accept()
                event.accepted = true
            }
        }
        onVisibleChanged: if (visible) keys.forceActiveFocus()

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: "#e614161c"
            border.width: 2
            border.color: "#3a3f4b"

            Text {
                x: 22; y: 12
                text: root.wins.length + " cửa sổ"
                color: "#9aa0ac"
                font.pixelSize: 14
            }

            Flow {
                x: 20; y: 40
                width: parent.width - 40
                spacing: 12

                Repeater {
                    model: root.wins
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool active: index === root.sel
                        width: win.tileW
                        height: win.tileH
                        radius: 14
                        color: active ? "#2b3a55" : "#1c1f27"
                        border.width: active ? 3 : 1
                        border.color: active ? "#7aa2f7" : "#2c313c"

                        Row {
                            x: 10; y: 8
                            spacing: 8
                            Image {
                                width: 22; height: 22
                                sourceSize: Qt.size(22, 22)
                                source: root.iconFor(modelData.cls)
                            }
                            Text {
                                width: win.tileW - 20 - 30 - 46
                                text: modelData.title
                                elide: Text.ElideRight
                                color: "#e6e8ee"
                                font.pixelSize: 13
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        Text {
                            anchors.right: parent.right; anchors.rightMargin: 10; y: 11
                            text: "WS " + modelData.ws
                            color: active ? "#7aa2f7" : "#9aa0ac"
                            font.pixelSize: 12; font.bold: true
                        }

                        Rectangle {
                            id: frame
                            x: 10; y: 38
                            width: parent.width - 20
                            height: parent.height - 48
                            radius: 8
                            color: "#0e1015"
                            clip: true
                            ScreencopyView {
                                id: shot
                                anchors.fill: parent
                                captureSource: (root.shown && modelData.toplevel) ? modelData.toplevel.wayland : null
                                live: true
                            }
                            Image {
                                anchors.centerIn: parent
                                visible: !shot.hasContent
                                width: 64; height: 64
                                sourceSize: Qt.size(64, 64)
                                source: root.iconFor(modelData.cls)
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: { root.sel = index; root.accept() }
                        }
                    }
                }
            }
        }
    }
}
