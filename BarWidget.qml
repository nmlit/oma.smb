import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Ui

// Knapp i baren som fäller ut menyn i Panel.qml, direkt under knappen.
// En instans per skärm; alla delar pluginets Service.
BarWidget {
  id: root

  readonly property string pluginId: "oma.smb"
  moduleName: pluginId

  property var service: null

  // Material Design Icons (Pictogrammers, Apache-2.0): folder-network.
  // Samma path som i icons/folder-network.svg.
  readonly property string iconPath: "M3,15V5A2,2 0 0,1 5,3H11L13,5H19A2,2 0 0,1 21,7V15A2,2 0 0,1 19,17H13V19H14A1,1 0 0,1 15,20H22V22H15A1,1 0 0,1 14,23H10A1,1 0 0,1 9,22H2V20H9A1,1 0 0,1 10,19H11V17H5A2,2 0 0,1 3,15Z"

  function bindService() {
    if (service || !bar || !bar.shell) return
    var s = bar.shell.serviceFor(pluginId)
    if (!s && typeof bar.shell.ensureService === "function") s = bar.shell.ensureService(pluginId)
    if (s) { service = s; injectPanel() }
  }

  onBarChanged: bindService()

  Timer {
    interval: 1000
    running: !root.service && !!root.bar
    repeat: true
    onTriggered: root.bindService()
  }

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("service" in target) target.service = root.service
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  function togglePanel() { if (panelLoader.item && panelLoader.item.toggle) panelLoader.item.toggle() }

  // Det baren behöver av en widget med panel (shell summon/hide/toggle).
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  function open() { if (panelLoader.item && panelLoader.item.openFromHotkey) panelLoader.item.openFromHotkey() }
  function close() { if (panelLoader.item && panelLoader.item.close) panelLoader.item.close() }
  function toggle() { togglePanel() }
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false
  function closeForPopoutSwitch() { if (panelLoader.item) panelLoader.item.closeForPopoutSwitch() }

  visible: service !== null
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: { root.injectPanel(); Qt.callLater(root.injectPanel) }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    slotSize: Style.bar.iconSlot
    tooltipText: "SMB-shares"
    // Inget färgbyte: samma förgrundsfärg som övriga ikoner.
    useActiveColor: false
    iconComponent: Component {
      Shape {
        width: 24
        height: 24
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          fillColor: button.foreground
          strokeColor: "transparent"
          strokeWidth: 0
          fillRule: ShapePath.OddEvenFill
          PathSvg { path: root.iconPath }
        }
      }
    }
    onPressed: function(b) { if (b === Qt.LeftButton) root.togglePanel() }
  }
}
