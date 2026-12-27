import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.kenji015.plugin-manager"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool popupOpen: false
  readonly property bool opened: popupOpen
  function open() { popupOpen = true }
  property var plugins: []
  property string query: ""
  property string armedId: ""
  property string error: ""

  // Switching these off would take away the bar, this widget, the menu, the
  // lock screen or password prompts.
  readonly property var essential: ["omarchy.bar", "omarchy.menu", "omarchy.lock", "omarchy.polkit", "omarchy.tray", "io.github.kenji015.plugin-manager"]

  readonly property var rows: {
    var q = query.toLowerCase()
    var sorted = plugins.filter(function(p) {
      return q === "" || (p.name + " " + p.id).toLowerCase().indexOf(q) !== -1
    }).map(function(p) {
      return {
        pluginId: String(p.id),
        name: String(p.name || p.id),
        kinds: (p.kinds || []).join(", "),
        on: !!p.enabled,
        own: !p.firstParty,
        locked: p.canDisable === false || (p.enabled && (essential.indexOf(p.id) !== -1 || essential.indexOf(p.clonedFrom) !== -1)),
        group: p.firstParty ? "builtin" : "own"
      }
    }).sort(function(a, b) {
      if (a.own !== b.own) return a.own ? -1 : 1
      return a.name.localeCompare(b.name)
    })
    // A heading row in front of each group.
    var out = []
    sorted.forEach(function(entry, i) {
      if (i === 0 || entry.group !== sorted[i - 1].group)
        out.push({ header: entry.group, count: sorted.filter(function(e) { return e.group === entry.group }).length })
      out.push(entry)
    })
    return out
  }

  function close() { popupOpen = false; armedId = "" }
  function refresh() { if (!lister.running) lister.running = true }

  // Arguments go as a list, never through a shell.
  function act(command) {
    if (action.running) return
    error = ""
    action.command = command
    action.running = true
  }

  onPopupOpenChanged: if (popupOpen) { query = ""; search.text = ""; error = ""; refresh() }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Process {
    id: lister
    command: ["omarchy-plugin-list", "--json"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { root.plugins = JSON.parse(text) } catch (e) { root.error = String(e) }
      }
    }
  }

  Process {
    id: action
    stderr: StdioCollector { id: actionErrors }
    onExited: function(code) {
      if (code !== 0) root.error = actionErrors.text.trim().slice(0, 200)
      root.refresh()
    }
  }

  // Disarms a delete button that was not confirmed.
  Timer { interval: 4000; running: root.armedId !== ""; onTriggered: root.armedId = "" }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\u{F0431}"
    tooltipText: strings.t("title")
    onPressed: root.popupOpen ? root.close() : root.popupOpen = true
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    bar: root.bar
    owner: root
    open: root.popupOpen
    focusTarget: search
    contentWidth: panel.fittedContentWidth(Style.space(420))
    contentHeight: panel.fittedContentHeight(Style.space(520))

    Item {
      anchors.fill: parent

      Column {
        id: header
        width: parent.width
        spacing: Style.space(8)

        Label { text: strings.t("title"); font.pixelSize: Style.font.subtitle; font.bold: true }

        Rectangle {
          width: parent.width
          height: search.implicitHeight + Style.space(10)
          radius: Style.cornerRadius
          color: "transparent"
          border.width: 1
          border.color: Commons.Color.popups.border

          FilterInput {
            id: search
            anchors.fill: parent
            anchors.margins: Style.space(5)
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            onTextChanged: root.query = text
            Keys.onEscapePressed: root.close()
          }
          Label {
            anchors.fill: search
            visible: search.text === ""
            opacity: 0.5
            text: strings.t("search")
          }
        }

        Label { visible: root.error !== ""; width: parent.width; wrapMode: Text.Wrap; color: Commons.Color.bar.active; text: root.error }
        Label { visible: root.rows.length === 0; text: strings.t("empty") }
      }

      ListView {
        id: list
        anchors.top: header.bottom
        anchors.topMargin: Style.space(8)
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.rows
        // Keep the scroll position when the list is re-read after an action.
        property real keptY: 0
        onContentYChanged: if (!action.running && !lister.running) keptY = contentY
        onModelChanged: if (root.query === "") Qt.callLater(function() { list.contentY = list.keptY })

        delegate: Item {
          id: row
          required property var modelData
          readonly property bool heading: modelData.header !== undefined
          readonly property bool armed: !heading && root.armedId === modelData.pluginId
          width: list.width
          height: heading ? Style.space(30) : Style.space(44)

          Label {
            visible: row.heading
            anchors.verticalCenter: parent.verticalCenter
            font.bold: true
            color: Commons.Color.accent
            text: row.heading ? strings.t(row.modelData.header) + " (" + row.modelData.count + ")" : ""
          }

          Column {
            visible: !row.heading
            anchors.left: parent.left
            anchors.right: controls.left
            anchors.rightMargin: Style.space(8)
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; text: row.modelData.name || "" }
            Label {
              width: parent.width
              opacity: 0.55
              font.pixelSize: Style.font.body - 2
              color: row.armed ? Commons.Color.bar.active : Commons.Color.popups.text
              text: row.heading ? "" : row.armed ? strings.t("confirm") : row.modelData.pluginId + " · " + row.modelData.kinds
            }
          }

          Row {
            id: controls
            visible: !row.heading
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(6)

            PanelActionButton {
              visible: !!row.modelData.own && !row.modelData.locked
              anchors.verticalCenter: parent.verticalCenter
              iconText: "\u{F01B4}"
              tooltipText: strings.t("remove")
              foreground: row.armed ? Commons.Color.bar.active : Commons.Color.popups.text
              hoverColor: Commons.Color.bar.active
              onClicked: {
                if (!row.armed) { root.armedId = row.modelData.pluginId; return }
                root.armedId = ""
                root.act(["omarchy-plugin-remove", row.modelData.pluginId, "--yes"])
              }
            }
            Label {
              visible: !!row.modelData.locked
              anchors.verticalCenter: parent.verticalCenter
              opacity: 0.5
              text: strings.t("protected")
            }
            ToggleSwitch {
              visible: !row.modelData.locked
              anchors.verticalCenter: parent.verticalCenter
              checked: !!row.modelData.on
              busy: action.running
              foreground: Commons.Color.popups.text
              onToggled: root.act([row.modelData.on ? "omarchy-plugin-disable" : "omarchy-plugin-enable", row.modelData.pluginId])
            }
          }
        }
      }
    }
  }
}
