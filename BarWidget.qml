pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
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
  property string tab: "own"
  property string armedId: ""
  property string error: ""

  // Switching these off would take away the bar, this widget, the menu, the
  // lock screen or password prompts.
  readonly property var essential: ["omarchy.bar", "omarchy.menu", "omarchy.lock", "omarchy.polkit", "omarchy.tray", "io.github.kenji015.plugin-manager"]

  // Every match of the search; the buttons count these per group.
  readonly property var matches: {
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
    return sorted
  }
  readonly property var rows: matches.filter(function(e) { return e.group === tab })

  function countFor(group) { return matches.filter(function(e) { return e.group === group }).length }

  function close() { popupOpen = false; armedId = "" }
  // The panel must not stay up over a window that went fullscreen.
  // The bar only tells an installed widget that asks for it.
  readonly property bool acceptsUnderFullscreen: true
  onUnderFullscreenChanged: if (underFullscreen) close()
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

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Commons.Style.font.family
    font.pixelSize: Commons.Style.font.body
    elide: Text.ElideRight
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\u{F0431}"
    // Fills the bar's thickness on either axis: the width of a left or right
    // bar, the height of a top or bottom one. The other side fits the icon.
    fixedWidth: root.vertical ? root.barSize : -1
    fixedHeight: root.vertical ? -1 : root.barSize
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
    contentWidth: panel.fittedContentWidth(Commons.Style.space(520))
    contentHeight: panel.fittedContentHeight(Commons.Style.space(520))

    Item {
      anchors.fill: parent

      Column {
        id: head
        width: parent.width
        spacing: Commons.Style.space(8)

        Label { text: strings.t("title"); font.pixelSize: Commons.Style.font.subtitle; font.bold: true }

        Rectangle {
          width: parent.width
          height: search.implicitHeight + Commons.Style.space(10)
          radius: Commons.Style.cornerRadius
          color: "transparent"
          border.width: 1
          border.color: Commons.Color.popups.border

          FilterInput {
            id: search
            anchors.fill: parent
            anchors.margins: Commons.Style.space(5)
            color: Commons.Color.popups.text
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.body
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

        ButtonGroup {
          focusable: false
          foreground: Commons.Color.popups.text
          value: root.tab
          options: ["own", "builtin"].map(function(g) {
            return { value: g, label: strings.t(g) + " (" + root.countFor(g) + ")" }
          })
          onChanged: function(value) {
            root.armedId = ""
            root.tab = value
            list.keptY = 0
            list.positionViewAtBeginning()
          }
        }

        Label { visible: root.error !== ""; width: parent.width; wrapMode: Text.Wrap; color: Commons.Color.bar.active; text: root.error }
        Label { visible: root.rows.length === 0; text: strings.t("empty") }
      }

      ListView {
        id: list
        anchors.top: head.bottom
        anchors.topMargin: Commons.Style.space(8)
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
          readonly property bool armed: root.armedId === modelData.pluginId
          width: list.width
          height: Commons.Style.space(44)

          Column {
            anchors.left: parent.left
            anchors.right: controls.left
            anchors.rightMargin: Commons.Style.space(8)
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; text: row.modelData.name }
            Label {
              width: parent.width
              opacity: 0.55
              font.pixelSize: Commons.Style.font.body - 2
              color: row.armed ? Commons.Color.bar.active : Commons.Color.popups.text
              text: row.armed ? strings.t("confirm") : row.modelData.pluginId + " · " + row.modelData.kinds
            }
          }

          Row {
            id: controls
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Commons.Style.space(6)

            Button {
              visible: row.armed
              anchors.verticalCenter: parent.verticalCenter
              text: strings.t("remove")
              bordered: true
              foreground: Commons.Color.bar.active
              accent: Commons.Color.bar.active
              onClicked: {
                root.armedId = ""
                root.act(["omarchy-plugin-remove", row.modelData.pluginId, "--yes"])
              }
            }
            Button {
              visible: row.armed
              anchors.verticalCenter: parent.verticalCenter
              text: strings.t("cancel")
              bordered: true
              foreground: Commons.Color.popups.text
              onClicked: root.armedId = ""
            }
            Label {
              visible: row.modelData.locked
              anchors.verticalCenter: parent.verticalCenter
              opacity: 0.5
              text: strings.t("protected")
            }
            ToggleSwitch {
              visible: !row.modelData.locked && !row.armed
              anchors.verticalCenter: parent.verticalCenter
              checked: row.modelData.on
              busy: action.running
              foreground: Commons.Color.popups.text
              onToggled: root.act([row.modelData.on ? "omarchy-plugin-disable" : "omarchy-plugin-enable", row.modelData.pluginId])
            }
            // Always takes its room, so the switches line up with and without it.
            Item {
              visible: !row.armed
              anchors.verticalCenter: parent.verticalCenter
              width: bin.implicitWidth
              height: bin.implicitHeight
              PanelActionButton {
                id: bin
                visible: row.modelData.own && !row.modelData.locked
                iconText: "\u{F01B4}"
                tooltipText: strings.t("remove")
                foreground: Commons.Color.popups.text
                hoverColor: Commons.Color.bar.active
                onClicked: root.armedId = row.modelData.pluginId
              }
            }
          }
        }
      }
    }
  }
}
