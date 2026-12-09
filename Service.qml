import QtQuick
import Quickshell
import Quickshell.Io

// Delat tillstånd för alla skärmar: listan med shares (från
// ~/.config/oma.smb/shares.conf, via smb.sh) och åtgärderna som startar
// monteringen och Folio. Pluginet känner inte till några andra plugins.
Item {
  id: root

  property var shell: null

  readonly property string pluginId: "oma.smb"
  readonly property string script: Qt.resolvedUrl("smb.sh").toString().replace("file://", "")

  // [{ name: "Media", url: "smb://…" }, …] i den ordning de står i filen.
  property var shares: []

  function reload() {
    if (listProc.running) return
    listProc.running = true
  }

  function parse(text) {
    var out = []
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i]
      if (line === "") continue
      var tab = line.indexOf("\t")
      if (tab <= 0) continue
      out.push({ name: line.substring(0, tab), url: line.substring(tab + 1) })
    }
    root.shares = out
  }

  // Monterar (om det behövs) och öppnar i Folio. Argumenten skickas som en
  // lista, aldrig genom ett skal.
  function openShare(index) {
    var s = root.shares[index]
    if (!s) return
    Quickshell.execDetached(["bash", root.script, "open", s.url])
  }

  function openConfigDir() {
    Quickshell.execDetached(["bash", root.script, "config-dir"])
  }

  Process {
    id: listProc
    command: ["bash", root.script, "list"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parse(text)
    }
  }

  Component.onCompleted: reload()

  // omarchy-shell -q oma.smb reload | list
  IpcHandler {
    target: root.pluginId
    function reload(): void { root.reload() }
    function list(): string { return JSON.stringify(root.shares) }
  }
}
