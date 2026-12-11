import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page
    property alias cfg_url: urlField.text
    property string cfg_list
    property alias cfg_file: fileField.text
    property alias cfg_dated: datedBox.checked
    property alias cfg_defaultWeeks: weeksBox.value
    readonly property bool remote: urlField.text.trim().length > 0
    property var lists: []
    property string status: ""

    // ask the server which lists it has, for the list picker
    function load() {
        const u = urlField.text.trim().replace(/\/+$/, "")
        lists = []
        if (!u) { status = ""; return }
        status = "Connecting…"
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            if (xhr.status === 200) {
                try {
                    lists = JSON.parse(xhr.responseText).map(l => ({ id: l.id, title: l.title + "  (" + l.id + ")" }))
                    status = ""
                    if (!lists.some(l => l.id === page.cfg_list) && lists.length) page.cfg_list = lists[0].id
                } catch (e) { status = "This doesn't look like todo-web" }
            } else if (xhr.status === 403) {
                status = "The server refused (403): add this host name to allowed_hosts in web.json"
            } else {
                status = "Can't reach the server" + (xhr.status ? " (HTTP " + xhr.status + ")" : "")
            }
        }
        xhr.open("GET", u + "/api/lists")
        xhr.send()
    }
    Component.onCompleted: load()

    Kirigami.FormLayout {
        QQC2.TextField {
            id: urlField
            Kirigami.FormData.label: "todo-web server:"
            placeholderText: "empty = local file, e.g. http://myserver:8770"
            implicitWidth: Kirigami.Units.gridUnit * 18
            onEditingFinished: page.load()
        }
        QQC2.ComboBox {
            id: listBox
            Kirigami.FormData.label: "List:"
            visible: page.remote
            enabled: page.lists.length > 0
            model: page.lists
            textRole: "title"
            valueRole: "id"
            currentIndex: page.lists.findIndex(l => l.id === page.cfg_list)
            onActivated: page.cfg_list = currentValue
        }
        QQC2.Label {
            visible: page.remote && page.status.length > 0
            text: page.status
            color: Kirigami.Theme.negativeTextColor
            wrapMode: Text.Wrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
        }
        QQC2.TextField {
            id: fileField
            Kirigami.FormData.label: "File:"
            visible: !page.remote
            placeholderText: "empty = ~/todo.md (full path)"
            implicitWidth: Kirigami.Units.gridUnit * 18
        }
        QQC2.CheckBox {
            id: datedBox
            Kirigami.FormData.label: "Dated items:"
            visible: !page.remote
            text: "Add form with start date + weeks"
        }
        QQC2.SpinBox {
            id: weeksBox
            Kirigami.FormData.label: "Default weeks:"
            from: 0
            to: 104
        }
        QQC2.Label {
            visible: page.remote
            text: "With a server set, dated lists come from the server's settings."
            opacity: 0.7
            wrapMode: Text.Wrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
        }
    }
}
