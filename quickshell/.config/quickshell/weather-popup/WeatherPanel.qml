import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../bar" // Assume components like Theme exist globally

Scope {
  id: root
  property var theme
  property string font: "JetBrainsMono Nerd Font"
  property bool isOpen: false
  property string weatherText: "Loading weather..."

  Component.onCompleted: {
    console.log("WeatherPanel loaded successfully!");
  }

  IpcHandler {
    target: "weather"
    function toggle(): void {
      console.log("Weather IPC toggled!");
      root.isOpen = !root.isOpen;
      if (root.isOpen) {
        root.weatherText = "Fetching live weather...\n(wttr.in)";
        weatherProc.running = true;
      }
    }
  }

  Process {
    id: weatherProc
    command: ["sh", "-c", "curl -s 'wttr.in/?0T'"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        root.weatherText = text;
      }
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: weatherWindow
      required property var modelData
      screen: modelData

      visible: root.isOpen
      focusable: true
      color: "transparent"

      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "quickshell-weather-panel"

      Shortcut {
        sequence: "Escape"
        onActivated: root.isOpen = false;
      }

      exclusionMode: ExclusionMode.Ignore

      anchors {
        top: true
        right: true
        bottom: true
        left: true
      }

      // Dim backdrop - click to close
      MouseArea {
        anchors.fill: parent
        onClicked: root.isOpen = false;
      }

      // The Popup Card anchored top-left (near the clock)
      Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 44
        anchors.leftMargin: 60
        width: 320
        height: 350
        radius: 16
        color: root.theme.bgBase
        border.color: root.theme.accentPrimary
        border.width: 1

        Column {
          id: contentCol
          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.margins: 20
          spacing: 20

          Column {
            spacing: 5
            anchors.horizontalCenter: parent.horizontalCenter

            Text {
              text: Time.timeString
              color: root.theme.accentPrimary
              font.pixelSize: 48
              font.family: root.font
              font.weight: Font.Bold
              anchors.horizontalCenter: parent.horizontalCenter
            }

            Text {
              text: Time.dateString
              color: root.theme.textPrimary
              font.pixelSize: 16
              font.family: root.font
              anchors.horizontalCenter: parent.horizontalCenter
            }
          }

          Rectangle {
            width: parent.width
            height: 1
            color: root.theme.bgSelected
          }

          Text {
            text: root.weatherText
            color: root.theme.textSecondary
            font.pixelSize: 12
            font.family: root.font
            anchors.horizontalCenter: parent.horizontalCenter
          }
        }
      }
    }
  }
}
