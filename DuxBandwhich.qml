import QtQuick
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

DesktopPluginComponent {
    id: root
    width: widgetWidth
    height: widgetHeight
    implicitWidth: widgetWidth
    implicitHeight: widgetHeight
    minWidth: 260
    minHeight: 200
    readonly property int defaultWidth: 380
    readonly property int defaultHeight: 340

    property string binary: (pluginData.binary ?? "").trim()
    property int maxRows: pluginData.maxRows ?? 6
    property int maxConns: pluginData.maxConnsPerApp ?? 3
    property string errorText: ""
    property var pending: ({ process: [], connection: [] })
    property var apps: []
    property real totalUp: 0
    property real totalDown: 0

    // name -> [pid, ...]; bandwhich's raw output has no PIDs, so they are looked up from `ps` (same comm names).
    property var pidMap: ({})
    function pidText(name) {
        const p = pidMap[name];
        if (!p || !p.length) return "";
        return " - " + p.slice(0, 2).join(", ") + (p.length > 2 ? " +" + (p.length - 2) : "");
    }

    function fmt(b) {
        const u = ["B", "K", "M", "G"]; let i = 0;
        while (b >= 1024 && i < 3) { b /= 1024; i++; }
        return (i ? b.toFixed(1) : Math.round(b)) + u[i] + "/s";
    }

    // Group connections under their process; unattributed connections go to "other".
    function commit() {
        const byName = {};
        for (const p of pending.process)
            byName[p.label] = { name: p.label, up: p.up, down: p.down, conns: [] };
        for (const c of pending.connection) {
            const n = c.extra || "other";
            if (!byName[n]) byName[n] = { name: n, up: 0, down: 0, conns: [], derived: true };
            byName[n].conns.push(c);
            if (byName[n].derived) { byName[n].up += c.up; byName[n].down += c.down; }
        }
        const list = Object.values(byName);
        let u = 0, d = 0;
        for (const a of list) {
            a.conns.sort((x, y) => (y.up + y.down) - (x.up + x.down));
            u += a.up; d += a.down;
        }
        list.sort((x, y) => (y.up + y.down) - (x.up + x.down));
        totalUp = u; totalDown = d; apps = list;
        pending = { process: [], connection: [] };
    }

    // bandwhich -r lines, e.g.
    //   process: <ts> "firefox" up/down Bps: 12/345 connections: 3
    //   connection: <ts> <eth0>:5000 => 1.2.3.4:443 (tcp) up/down Bps: 1/2 process: "firefox"
    //   remote_address: <ts> 1.2.3.4 up/down Bps: 1/2 connections: 1
    function parseLine(line) {
        line = line.trim();
        if (line === "") return;
        if (line.startsWith("Refreshing")) { commit(); return; }
        const m = line.match(/^(process|connection|remote_address): <\d+> (.*?) up\/down Bps: (\d+)\/(\d+)(?: (?:connections|process): (.*))?$/);
        if (m) {
            errorText = "";
            let label = m[2].replace(/^"|"$/g, "");
            let extra = (m[5] || "").replace(/^"|"$/g, "");
            if (m[1] === "remote_address") return; // derived from connection lines instead
            const e = { label: label, extra: extra, up: +m[3], down: +m[4] };
            if (m[1] === "connection") {
                const c = label.match(/^<[^>]*>:(\S+) => (\S+) \((\w+)\)$/);
                e.port = c ? c[1] : ""; e.remote = c ? c[2] : label; e.proto = c ? c[3] : "";
            }
            pending[m[1]].push(e);
            return;
        }
        if (line.startsWith("DUXBW_NOTFOUND")) {
            const b = line.substring(15);
            errorText = b ? "bandwhich binary not executable: " + b + "\nFix the 'binary' setting."
                          : "bandwhich not found (searched PATH, /home/linuxbrew/.linuxbrew/bin, ~/.linuxbrew/bin).\nInstall it (brew install bandwhich) or set the 'binary' setting.";
            return;
        }
        if (/Insufficient permissions|Permission denied|Operation not permitted/i.test(line))
            errorText = "bandwhich lacks capture permissions.\nRun once:\nsudo setcap cap_sys_ptrace,cap_dac_read_search,cap_net_raw,cap_net_admin+ep $(readlink -f $(which bandwhich))";
    }

    Process {
        id: psProc
        command: ["ps", "-eo", "pid=,comm="]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.split("\n")) {
                    const x = l.match(/^\s*(\d+)\s+(.+?)\s*$/);
                    if (x) (m[x[2]] = m[x[2]] || []).push(+x[1]);
                }
                root.pidMap = m;
            }
        }
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!psProc.running) psProc.running = true }

    Process {
        id: proc
        running: true
        // Resolve like `which`, with brew paths added since Quickshell's env may lack them.
        // An explicit `binary` setting (other than "bandwhich") overrides resolution.
        command: ["sh", "-c",
            'PATH="$PATH:/home/linuxbrew/.linuxbrew/bin:$HOME/.linuxbrew/bin"; '
            + 'b="$1"; if [ -z "$b" ] || [ "$b" = bandwhich ]; then b=$(command -v bandwhich) || { echo "DUXBW_NOTFOUND"; exit 127; }; fi; '
            + '[ -x "$b" ] || { echo "DUXBW_NOTFOUND $b"; exit 127; }; exec "$b" -r 2>&1',
            "sh", root.binary]
        stdout: SplitParser { onRead: line => root.parseLine(line) }
        onExited: code => {
            if (root.errorText === "")
                root.errorText = code === 127 ? "bandwhich not found" : "bandwhich exited (" + code + ")";
            restart.start();
        }
    }
    Timer { id: restart; interval: 10000; onTriggered: proc.running = true }

    Rectangle {
        anchors.fill: parent
        radius: Theme.cornerRadius
        color: Theme.withAlpha(Theme.surfaceContainer, 0.92)

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spacingM
            spacing: Theme.spacingS

            Row {
                width: parent.width
                spacing: Theme.spacingS
                DIcon { name: "network_check"; size: Theme.iconSize; color: Theme.primary }
                StyledText { text: "Bandwhich"; font.pixelSize: Theme.fontSizeMedium; font.weight: Font.Medium; color: Theme.surfaceText }
                Item { width: 1; height: 1 }
                StyledText { text: "↑ " + root.fmt(root.totalUp) + "   ↓ " + root.fmt(root.totalDown); font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText; anchors.verticalCenter: parent.verticalCenter }
            }

            StyledText {
                visible: root.errorText !== ""
                width: parent.width
                wrapMode: Text.WrapAnywhere
                text: root.errorText
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.error
            }

            Flickable {
                width: parent.width
                height: parent.height - y
                clip: true
                contentHeight: appCol.implicitHeight
                visible: root.errorText === ""
                Column {
                    id: appCol
                    width: parent.width
                    spacing: Theme.spacingXS
                    Repeater {
                        model: root.apps.slice(0, root.maxRows)
                        Column {
                            id: appItem
                            required property var modelData
                            width: appCol.width
                            spacing: 1
                            readonly property real peak: Math.max(1, root.apps.length ? root.apps[0].up + root.apps[0].down : 1)
                            Item {
                                width: parent.width
                                height: Theme.fontSizeMedium * 2.2
                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.cornerRadius / 2
                                    color: Theme.withAlpha(Theme.primary, 0.12)
                                }
                                Rectangle {
                                    anchors.left: parent.left; anchors.bottom: parent.bottom
                                    height: 3; radius: 1.5
                                    width: parent.width * (appItem.modelData.up + appItem.modelData.down) / appItem.peak
                                    color: Theme.withAlpha(Theme.primary, 0.6)
                                }
                                StyledText {
                                    anchors.left: parent.left; anchors.leftMargin: Theme.spacingS; anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width * 0.58; elide: Text.ElideRight
                                    text: appItem.modelData.name + root.pidText(appItem.modelData.name) + "  (" + appItem.modelData.conns.length + ")"
                                    font.pixelSize: Theme.fontSizeMedium; font.weight: Font.Bold; color: Theme.surfaceText
                                }
                                StyledText {
                                    anchors.right: parent.right; anchors.rightMargin: Theme.spacingS; anchors.verticalCenter: parent.verticalCenter
                                    text: "↑" + root.fmt(appItem.modelData.up) + "  ↓" + root.fmt(appItem.modelData.down)
                                    font.pixelSize: Theme.fontSizeSmall; font.weight: Font.Medium; color: Theme.surfaceText
                                }
                            }
                            Repeater {
                                model: appItem.modelData.conns.slice(0, root.maxConns)
                                Item {
                                    required property var modelData
                                    width: appItem.width
                                    height: Theme.fontSizeSmall * 1.5
                                    StyledText {
                                        x: Theme.spacingL
                                        width: parent.width * 0.62 - Theme.spacingL; elide: Text.ElideMiddle
                                        text: ":" + modelData.port + " " + modelData.proto + " → " + modelData.remote
                                        font.pixelSize: Theme.fontSizeSmall - 1; color: Theme.surfaceVariantText
                                    }
                                    StyledText {
                                        anchors.right: parent.right
                                        text: "↑" + root.fmt(modelData.up) + "  ↓" + root.fmt(modelData.down)
                                        font.pixelSize: Theme.fontSizeSmall - 1; color: Theme.surfaceVariantText
                                    }
                                }
                            }
                            StyledText {
                                visible: appItem.modelData.conns.length > root.maxConns
                                x: Theme.spacingL
                                text: "+" + (appItem.modelData.conns.length - root.maxConns) + " more"
                                font.pixelSize: Theme.fontSizeSmall - 2; color: Theme.surfaceVariantText
                            }
                        }
                    }
                }
            }

            StyledText {
                visible: root.errorText === "" && root.apps.length === 0
                text: "Waiting for traffic…"
                font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText
            }
        }
    }
}
