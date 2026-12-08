import QtQuick
import qs.Commons
import qs.Ui

// Menyn under knappen, en rad per share i den ordning de står i shares.conf.
//   vänsterklick / Retur   montera (om det behövs) och öppna i Folio
//   högerklick             öppna konfigmappen i Folio
// Menyn stängs vid val, klick utanför och Esc.
Panel {
  id: root
  moduleName: "oma.smb"
  manageIpc: false     // IPC finns i Service.qml

  property var anchorItem: null
  property var service: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  readonly property var shares: service ? service.shares : []
  readonly property int rowCount: Math.max(1, shares.length)
  property int cursor: -1

  function open() {
    if (service) service.reload()
    cursor = -1
    root.controller.show()
  }

  function openFromHotkey() { open() }

  // Dölj först; allt efter är städning.
  function close() {
    root.controller.hide()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function choose(index) {
    if (service) service.openShare(index)
    close()
  }

  function chooseConfig() {
    if (service) service.openConfigDir()
    close()
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: false
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(240))
    contentHeight: panel.fittedContentHeight(list.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onMoveRequested: function(dx, dy) {
        if (dy === 0 || root.shares.length === 0) return
        var n = root.shares.length
        root.cursor = root.cursor < 0 ? (dy > 0 ? 0 : n - 1) : (root.cursor + dy + n) % n
      }
      onActivateRequested: function(modifiers) {
        if (root.cursor >= 0 && root.cursor < root.shares.length) root.choose(root.cursor)
      }

      Column {
        id: list
        width: parent.width

        Repeater {
          model: root.shares

          Rectangle {
            id: row
            required property var modelData
            required property int index
            width: list.width
            height: Style.spacing.popupRowHeight
            radius: Style.cornerRadius
            color: rowMouse.containsMouse || root.cursor === index ? Style.hoverFill : "transparent"

            Text {
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.leftMargin: Style.spacing.controlPaddingX
              anchors.rightMargin: Style.spacing.controlPaddingX
              textFormat: Text.PlainText
              elide: Text.ElideRight
              text: row.modelData.name
              color: Color.popups.text
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }

            MouseArea {
              id: rowMouse
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              cursorShape: Qt.PointingHandCursor
              onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) root.chooseConfig()
                else root.choose(row.index)
              }
            }
          }
        }

        // Tom lista: en rad som förklarar, högerklick öppnar konfigmappen.
        Rectangle {
          visible: root.shares.length === 0
          width: list.width
          height: visible ? Style.spacing.popupRowHeight : 0
          radius: Style.cornerRadius
          color: emptyMouse.containsMouse ? Style.hoverFill : "transparent"

          Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Style.spacing.controlPaddingX
            anchors.rightMargin: Style.spacing.controlPaddingX
            textFormat: Text.PlainText
            elide: Text.ElideRight
            text: "Inga shares – högerklicka"
            color: Color.popups.text
            opacity: 0.6
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          MouseArea {
            id: emptyMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: root.chooseConfig()
          }
        }
      }
    }
  }
}
