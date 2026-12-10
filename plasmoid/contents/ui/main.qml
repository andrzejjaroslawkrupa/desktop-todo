import QtQuick
import QtCore
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5S
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    readonly property string home: String(StandardPaths.writableLocation(StandardPaths.HomeLocation)).replace(/^file:\/\//, "")
    readonly property string file: Plasmoid.configuration.file || (home + "/todo.md")
    // the widget ships its own copy of todo.py (contents/code), so it needs nothing else installed
    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("../code/todo.py")).replace(/^file:\/\//, ""))
    readonly property string tool: "TODO_FILE=" + q(file) + " python3 " + q(script)
    onFileChanged: { lastJson = ""; items = []; refresh() }
    readonly property bool dated: Plasmoid.configuration.dated
    property var items: []
    readonly property string title: (items.length && items[0].kind === "title") ? items[0].text : "Todo"
    property string lastJson: ""
    property int seq: 0

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground

    function esc(s) { return String(s || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function run(args) {
        seq++
        exec.connectSource(tool + " " + args + " #" + seq)
    }
    function refresh() { exec.connectSource(tool + " json") }

    P5S.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source)
            if (source === root.tool + " json") {
                const out = data["stdout"]
                if (out && out !== root.lastJson) {
                    root.lastJson = out
                    try { root.items = JSON.parse(out) } catch (e) {}
                }
            } else {
                root.refresh()
            }
        }
    }

    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    fullRepresentation: ColumnLayout {
        id: rep
        Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        Layout.minimumHeight: Kirigami.Units.gridUnit * 10
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredHeight: Kirigami.Units.gridUnit * 26
        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            Layout.fillWidth: true
            PlasmaExtras.Heading {
                level: 2
                text: root.title
                Layout.fillWidth: true
            }
            PC3.ToolButton {
                icon.name: "edit-clear-history"
                display: PC3.AbstractButton.IconOnly
                text: "Remove done items"
                PC3.ToolTip.text: text; PC3.ToolTip.visible: hovered
                onClicked: root.run("clear")
            }
            PC3.ToolButton {
                icon.name: "document-edit"
                display: PC3.AbstractButton.IconOnly
                text: "Open todo.md in editor"
                PC3.ToolTip.text: text; PC3.ToolTip.visible: hovered
                onClicked: Qt.openUrlExternally("file://" + root.file)
            }
        }

        PC3.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            ListView {
                id: list
                model: root.items
                clip: true
                spacing: 2
                delegate: Item {
                    id: row
                    required property var modelData
                    width: list.width
                    visible: modelData.kind !== "title"
                    height: modelData.kind === "title" ? 0 : modelData.kind === "task"
                            ? Math.max(cb.implicitHeight, label.implicitHeight) + 2
                            : label.implicitHeight + (modelData.kind === "heading" ? Kirigami.Units.smallSpacing * 3 : 4)
                    HoverHandler { id: hover }

                    PC3.CheckBox {
                        id: cb
                        visible: row.modelData.kind === "task"
                        anchors.left: parent.left
                        anchors.top: parent.top
                        checked: !!row.modelData.done
                        onClicked: root.run("toggle-line " + row.modelData.line)
                    }
                    PC3.Label {
                        id: label
                        anchors.left: row.modelData.kind === "task" ? cb.right : parent.left
                        anchors.right: pill.left
                        anchors.rightMargin: pill.width > 0 ? Kirigami.Units.smallSpacing : 0
                        anchors.bottom: row.modelData.kind === "heading" ? parent.bottom : undefined
                        anchors.top: row.modelData.kind === "task" ? parent.top : undefined
                        topPadding: row.modelData.kind === "task" ? Math.max(0, (cb.implicitHeight - fm.height) / 2) : 0
                        FontMetrics { id: fm; font: label.font }
                        textFormat: Text.StyledText
                        text: root.esc(row.modelData.text) + (row.modelData.startText
                              ? "<br><small>start " + row.modelData.startText + " · +" + root.esc(row.modelData.span) + "</small>" : "")
                        wrapMode: Text.Wrap
                        font.bold: row.modelData.kind === "heading"
                        font.strikeout: !!row.modelData.done
                        opacity: row.modelData.done ? 0.5 : (row.modelData.kind === "text" ? 0.8 : 1)
                        TapHandler {
                            enabled: row.modelData.kind === "task"
                            onTapped: root.run("toggle-line " + row.modelData.line)
                        }
                    }
                    Rectangle {
                        id: pill
                        readonly property bool has: row.modelData.kind === "task" && !!row.modelData.dueText
                        readonly property string st: row.modelData.done ? "done" : (row.modelData.status || "")
                        anchors.right: del.left
                        y: Math.max(0, (cb.implicitHeight - height) / 2)
                        width: has ? dueLabel.implicitWidth + Kirigami.Units.smallSpacing * 3 : 0
                        height: dueLabel.implicitHeight + 2
                        visible: has
                        radius: height / 2
                        color: st === "green" ? "#2e9d4f" : st === "yellow" ? "#d9a514" : st === "red" ? "#d64545"
                             : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)
                        PC3.Label {
                            id: dueLabel
                            anchors.centerIn: parent
                            text: row.modelData.dueText || ""
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            font.bold: pill.st === "green" || pill.st === "yellow" || pill.st === "red"
                            color: pill.st === "yellow" ? "#1f1a00" : (pill.st === "green" || pill.st === "red") ? "white" : Kirigami.Theme.textColor
                            opacity: pill.st === "done" ? 0.5 : 1
                        }
                        HoverHandler { id: pillHover }
                        PC3.ToolTip.text: row.modelData.from ? row.modelData.from + " = " + row.modelData.dueText : row.modelData.dueText || ""
                        PC3.ToolTip.visible: pillHover.hovered && !!row.modelData.from
                    }
                    PC3.ToolButton {
                        id: del
                        anchors.right: parent.right
                        anchors.top: parent.top
                        width: row.modelData.kind === "task" ? implicitWidth : 0
                        visible: row.modelData.kind === "task" && hover.hovered
                        icon.name: "edit-delete-remove"
                        display: PC3.AbstractButton.IconOnly
                        text: "Delete"
                        onClicked: root.run("rm-line " + row.modelData.line)
                    }
                }
                PlasmaExtras.PlaceholderMessage {
                    anchors.centerIn: parent
                    width: parent.width - Kirigami.Units.gridUnit * 2
                    visible: list.count === 0 || (list.count === 1 && root.items[0].kind === "title")
                    text: "Nothing to do"
                }
            }
        }

        PC3.TextField {
            id: input
            Layout.fillWidth: true
            placeholderText: root.dated ? "Nazwa (Enter = dodaj)" : "Add item and press Enter"
            onAccepted: rep.submit()
            onActiveFocusChanged: if (activeFocus && !text.length) startField.text = rep.today()
        }
        RowLayout {
            visible: root.dated
            Layout.fillWidth: true
            PC3.Label { text: "Start" }
            PC3.TextField {
                id: startField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                text: rep.today()
                placeholderText: "dd.mm.rrrr"
                color: rep.parseDate(text) ? Kirigami.Theme.textColor : Kirigami.Theme.negativeTextColor
                onAccepted: rep.submit()
            }
            PC3.Label { text: "+" }
            PC3.SpinBox {
                id: weeksBox
                from: 0; to: 104
                value: Plasmoid.configuration.defaultWeeks
                editable: true
            }
            PC3.Label { text: "tyg."; Layout.fillWidth: true }
            PC3.Button {
                text: "Dodaj"
                icon.name: "list-add"
                enabled: input.text.trim().length > 0 && !!rep.parseDate(startField.text)
                onClicked: rep.submit()
            }
        }

        function pad(n) { return (n < 10 ? "0" : "") + n }
        function today() { const d = new Date(); return pad(d.getDate()) + "." + pad(d.getMonth() + 1) + "." + d.getFullYear() }
        function parseDate(t) {  // dd.mm.yyyy or dd.mm.yy -> "dd.mm.yyyy" or ""
            const m = String(t).trim().match(/^(\d{1,2})\.(\d{1,2})\.(\d{2}|\d{4})$/)
            if (!m) return ""
            let y = +m[3]; if (y < 100) y += 2000
            const d = new Date(y, +m[2] - 1, +m[1])
            if (d.getFullYear() !== y || d.getMonth() !== +m[2] - 1 || d.getDate() !== +m[1]) return ""
            return pad(+m[1]) + "." + pad(+m[2]) + "." + y
        }
        function submit() {
            const name = input.text.trim()
            if (!name.length) return
            if (root.dated) {
                const start = parseDate(startField.text)
                if (!start) return
                root.run("add " + root.q(name + " @" + start + (weeksBox.value > 0 ? "+" + weeksBox.value + "w" : "")))
                startField.text = today()
                weeksBox.value = Plasmoid.configuration.defaultWeeks
            } else {
                root.run("add " + root.q(name))
            }
            input.text = ""
        }
    }
}
