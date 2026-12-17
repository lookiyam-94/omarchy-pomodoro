import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Pomodoro timer in the bar.
//
// Left click   start / pause / resume
// Middle click skip to the next phase
// Right click  open the card (phase, round, Start/Pause, Skip, Reset)
//
// Idle it shows only a timer icon. Running it shows the phase icon and mm:ss.
// The countdown is kept as an end timestamp, so it stays right across suspend.
//
// Settings (per-widget, in shell.json's layout entry):
//   workMinutes             default 25
//   shortBreakMinutes       default 5
//   longBreakMinutes        default 15
//   sessionsBeforeLongBreak default 4
//   autoStart               default true: the next phase starts by itself
BarWidget {
  id: root
  moduleName: "lookiyam.pomodoro"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property int workMinutes: clampInt(setting("workMinutes", 25), 1, 180, 25)
  readonly property int shortMinutes: clampInt(setting("shortBreakMinutes", 5), 1, 60, 5)
  readonly property int longMinutes: clampInt(setting("longBreakMinutes", 15), 1, 120, 15)
  readonly property int roundsPerSet: clampInt(setting("sessionsBeforeLongBreak", 4), 1, 12, 4)
  readonly property bool autoStart: setting("autoStart", true) !== false

  // "work" | "short" | "long"
  property string phase: "work"
  property bool running: false
  property bool started: false      // false = idle, nothing on the clock yet
  property double endAt: 0          // epoch ms while running
  property double remainingMs: 0    // while paused
  property double nowMs: Date.now()
  property int completed: 0         // focus sessions finished since reset
  property bool popupOpen: false

  readonly property double leftMs: running ? Math.max(0, endAt - nowMs) : remainingMs
  readonly property string clockText: formatClock(leftMs)
  readonly property int round: (completed % roundsPerSet) + (phase === "work" ? 1 : 0) || roundsPerSet
  readonly property string phaseIcon: phase === "work" ? "\u{F051B}" : "\u{F0176}"
  readonly property string phaseName: strings.t("phase." + phase)

  function clampInt(v, lo, hi, fallback) {
    var n = parseInt(v, 10)
    if (isNaN(n)) return fallback
    return Math.min(hi, Math.max(lo, n))
  }

  function minutesFor(p) {
    return p === "work" ? workMinutes : (p === "long" ? longMinutes : shortMinutes)
  }

  function formatClock(ms) {
    var total = Math.ceil(ms / 1000)
    var m = Math.floor(total / 60)
    var s = total % 60
    return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
  }

  function start() {
    if (!started) {
      phase = "work"
      remainingMs = minutesFor("work") * 60000
      started = true
    }
    nowMs = Date.now()
    endAt = nowMs + remainingMs
    running = true
  }

  function pause() {
    if (!running) return
    remainingMs = Math.max(0, endAt - Date.now())
    running = false
  }

  function toggle() { if (running) pause(); else start() }

  function reset() {
    running = false
    started = false
    phase = "work"
    completed = 0
    remainingMs = 0
  }

  // Move to the next phase. notify = true when the clock ran out by itself.
  function advance(notify) {
    if (!started) return
    if (phase === "work") {
      completed++
      phase = (completed % roundsPerSet === 0) ? "long" : "short"
    } else {
      phase = "work"
    }
    remainingMs = minutesFor(phase) * 60000
    if (notify) {
      announce()
      running = autoStart
    }
    if (running) {
      nowMs = Date.now()
      endAt = nowMs + remainingMs
    }
  }

  function announce() {
    var title = phase === "work" ? strings.t("notify.work.title") : strings.t("notify." + phase + ".title")
    var body = (phase === "work" ? strings.t("notify.work.body") : strings.t("notify.break.body"))
      .arg(minutesFor(phase))
    root.bar.run("omarchy-notification-send -u normal -g " + shellQuote(phaseIcon) + " "
      + shellQuote(title) + " " + shellQuote(body))
  }

  function shellQuote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

  function close() { popupOpen = false }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Ticks only while counting; an idle or paused widget runs no timer.
  Timer {
    interval: 1000
    repeat: true
    running: root.running
    triggeredOnStart: true
    onTriggered: {
      root.nowMs = Date.now()
      if (root.nowMs >= root.endAt) root.advance(true)
    }
  }

  IpcHandler {
    target: "lookiyam.pomodoro"
    function toggle(): void { root.toggle() }
    function skip(): void { root.advance(false) }
    function reset(): void { root.reset() }
    function status(): string {
      return root.started ? root.phase + " " + root.clockText + (root.running ? "" : " paused") : "idle"
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.started ? root.phaseIcon + " " + root.clockText : "\u{F051B}"
    dimmed: root.started && !root.running
    active: root.running && root.phase !== "work"
    tooltipText: !root.started ? strings.t("tooltip.idle")
      : (root.running ? strings.t("tooltip.running") : strings.t("tooltip.paused"))
          .arg(root.phaseName).arg(root.clockText)
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.popupOpen = !root.popupOpen
      else if (mouseButton === Qt.MiddleButton) root.advance(false)
      else root.toggle()
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(260))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)

      Text {
        textFormat: Text.PlainText
        text: root.phaseIcon + "  " + root.phaseName
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Text {
        textFormat: Text.PlainText
        text: root.started ? root.clockText : root.formatClock(root.workMinutes * 60000)
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle * 2
        font.bold: true
      }
      Text {
        textFormat: Text.PlainText
        text: strings.t("popup.round").arg(Commons.I18n.formatNumber(root.round))
                .arg(Commons.I18n.formatNumber(root.roundsPerSet))
              + "  ·  " + strings.tn("popup.done", root.completed).arg(Commons.I18n.formatNumber(root.completed))
        color: Commons.Color.popups.text
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      Row {
        spacing: Style.space(6)
        Button {
          text: root.running ? strings.t("button.pause")
            : (root.started ? strings.t("button.resume") : strings.t("button.start"))
          bordered: true
          onClicked: root.toggle()
        }
        Button {
          text: strings.t("button.skip")
          bordered: true
          enabled: root.started
          onClicked: root.advance(false)
        }
        Button {
          text: strings.t("button.reset")
          bordered: true
          enabled: root.started
          onClicked: root.reset()
        }
      }
    }
  }
}
