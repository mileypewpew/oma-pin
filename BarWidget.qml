import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "mileypewpew.oma-pin"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Absolute path to the bundled helper, resolved from this file's location.
  readonly property string helper: Qt.resolvedUrl("bin/camwatch").toString().replace(/^file:\/\//, "")

  // `count` (find over /proc) is the ground truth for whether a capture node is
  // held. inotify open/close events are NOT counted — fd dup, format probing and
  // interleaved device enumeration make them wildly unbalanced (observed 103
  // OPEN / 104 CLOSE across one capture). Events are used only to *wake* the
  // poll: when the camera is truly idle there are no events, so nothing runs.
  property bool inUse: false        // last count() saw a real holder
  property bool linger: false       // keep lit briefly after release
  readonly property bool alert: inUse || linger

  property bool activeRecently: false
  readonly property int pollMs: 400      // while active: catches a ~500ms grab, rejects sub-ms enumeration
  readonly property int activityMs: 2500 // stop polling this long after the last event
  readonly property int lingerMs: 4000   // keep lit this long after the camera is released

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Process {
    id: monitor
    command: [root.helper, "monitor"]
    running: true
    stdout: SplitParser {
      // Any open/close means the camera subsystem is active: wake the poll and,
      // if we were idle, verify immediately so a capture start is caught fast.
      onRead: function (line) {
        if (!root.activeRecently)
          verify.running = true
        root.activeRecently = true
        activityWindow.restart()
      }
    }
    // inotifywait exits if the node vanishes or none exists yet; respawn so a
    // hot-plugged camera is picked up.
    onExited: respawn.start()
  }
  Timer {
    id: respawn
    interval: 2000
    onTriggered: monitor.running = true
  }
  Timer {
    id: activityWindow
    interval: root.activityMs
    onTriggered: root.activeRecently = false
  }

  // Ground-truth poll. Runs only while the subsystem is active or already in use,
  // so an idle machine does no work.
  Timer {
    id: poll
    interval: root.pollMs
    repeat: true
    running: root.activeRecently || root.inUse
    onTriggered: verify.running = true
  }

  Process {
    id: verify
    command: [root.helper, "count"]
    stdout: StdioCollector {
      id: vout
      onStreamFinished: {
        var held = (parseInt(vout.text.trim()) || 0) > 0
        root.inUse = held
        if (held) {
          root.linger = true
          lingerTimer.restart()
        }
      }
    }
  }

  Timer {
    id: lingerTimer
    interval: root.lingerMs
    onTriggered: root.linger = false
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar

    // Filled camera while in use, hollow outline when idle.
    text: root.alert ? "󰄀" : "󰵝"
    active: root.alert
    tooltipText: root.alert ? strings.t("inuse") : strings.t("idle")

    opacity: 1.0

    // Gentle pulse while alerting, to draw the eye. Runs only when animations
    // are enabled; otherwise the icon just stays solid.
    SequentialAnimation {
      running: root.alert && Style.duration(600) > 0
      loops: Animation.Infinite
      onRunningChanged: if (!running)
        button.opacity = 1.0
      NumberAnimation {
        target: button
        property: "opacity"
        from: 1.0
        to: 0.5
        duration: Style.duration(600)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: button
        property: "opacity"
        to: 1.0
        duration: Style.duration(600)
        easing.type: Easing.OutCubic
      }
    }
  }
}
