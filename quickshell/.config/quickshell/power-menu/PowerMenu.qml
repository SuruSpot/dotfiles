import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
  id: root
  property var theme: DefaultTheme {}
  property string font: "JetBrainsMono Nerd Font"
  property bool isOpen: false

  IpcHandler {
    target: "powermenu"
    function toggle(): void {
      root.isOpen = !root.isOpen;
    }
  }

  Process { id: cmdProc; running: false }

  function runCmd(cmd) {
    root.isOpen = false;
    cmdProc.command = ["sh", "-c", cmd];
    cmdProc.running = true;
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: powerWindow
      required property var modelData
      screen: modelData

      visible: root.isOpen
      focusable: true
      color: "transparent"

      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "quickshell-powermenu"

      Shortcut {
        sequence: "Escape"
        onActivated: root.isOpen = false
      }

      exclusionMode: ExclusionMode.Ignore

      anchors {
        top: true
        right: true
        bottom: true
        left: true
      }

      // Dark translucent backdrop
      MouseArea {
        anchors.fill: parent
        onClicked: root.isOpen = false

        Rectangle {
          anchors.fill: parent
          color: root.theme.bgOverlay
        }
      }

      // Center card
      Rectangle {
        anchors.centerIn: parent
        width: 520
        height: 220
        radius: 20
        gradient: Gradient {
          GradientStop {
            position: 0.0
            color: Qt.rgba(root.theme.bgBase.r + 0.05, root.theme.bgBase.g + 0.05, root.theme.bgBase.b + 0.05, 0.85)
          }
          GradientStop {
            position: 1.0
            color: Qt.rgba(root.theme.bgBase.r, root.theme.bgBase.g, root.theme.bgBase.b, 0.76)
          }
        }
        border.color: Qt.rgba(1, 1, 1, 0.14)
        border.width: 1

        MouseArea {
          anchors.fill: parent
          onClicked: event => event.accepted = true
        }

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: 24
          spacing: 20

          // Title
          RowLayout {
            Layout.fillWidth: true
            Text {
              text: "Power Options"
              color: root.theme.textPrimary
              font.pixelSize: 18
              font.family: root.font
              font.bold: true
              Layout.fillWidth: true
            }

            Text {
              text: "Esc to cancel"
              color: root.theme.textMuted
              font.pixelSize: 12
              font.family: root.font
            }
          }

          // 5 Action buttons
          RowLayout {
            Layout.fillWidth: true
            spacing: 12

            // Lock
            Rectangle {
              Layout.fillWidth: true
              height: 90
              radius: 14
              color: lockHover.containsMouse ? root.theme.bgHover : root.theme.bgSurface
              border.color: lockHover.containsMouse ? root.theme.accentPrimary : "transparent"
              border.width: 1

              Column {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "󰌾"; color: root.theme.accentPrimary; font.pixelSize: 28; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Lock"; color: root.theme.textPrimary; font.pixelSize: 12; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
              }

              MouseArea {
                id: lockHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.runCmd("hyprlock")
              }
            }

            // Suspend
            Rectangle {
              Layout.fillWidth: true
              height: 90
              radius: 14
              color: suspHover.containsMouse ? root.theme.bgHover : root.theme.bgSurface
              border.color: suspHover.containsMouse ? root.theme.accentCyan : "transparent"
              border.width: 1

              Column {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "󰤄"; color: root.theme.accentCyan; font.pixelSize: 28; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Sleep"; color: root.theme.textPrimary; font.pixelSize: 12; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
              }

              MouseArea {
                id: suspHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.runCmd("systemctl suspend")
              }
            }

            // Logout
            Rectangle {
              Layout.fillWidth: true
              height: 90
              radius: 14
              color: outHover.containsMouse ? root.theme.bgHover : root.theme.bgSurface
              border.color: outHover.containsMouse ? root.theme.accentOrange : "transparent"
              border.width: 1

              Column {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "󰍃"; color: root.theme.accentOrange; font.pixelSize: 28; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Logout"; color: root.theme.textPrimary; font.pixelSize: 12; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
              }

              MouseArea {
                id: outHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.runCmd("hyprctl dispatch exit")
              }
            }

            // Reboot
            Rectangle {
              Layout.fillWidth: true
              height: 90
              radius: 14
              color: rebHover.containsMouse ? root.theme.bgHover : root.theme.bgSurface
              border.color: rebHover.containsMouse ? root.theme.accentGreen : "transparent"
              border.width: 1

              Column {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "󰜉"; color: root.theme.accentGreen; font.pixelSize: 28; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Reboot"; color: root.theme.textPrimary; font.pixelSize: 12; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
              }

              MouseArea {
                id: rebHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.runCmd("systemctl reboot")
              }
            }

            // Shutdown
            Rectangle {
              Layout.fillWidth: true
              height: 90
              radius: 14
              color: shutHover.containsMouse ? root.theme.accentRed : root.theme.bgSurface
              border.color: shutHover.containsMouse ? "#ffffff" : "transparent"
              border.width: 1

              Column {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "⏻"; color: shutHover.containsMouse ? "#ffffff" : root.theme.accentRed; font.pixelSize: 28; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: "Shutdown"; color: shutHover.containsMouse ? "#ffffff" : root.theme.textPrimary; font.pixelSize: 12; font.family: root.font; anchors.horizontalCenter: parent.horizontalCenter }
              }

              MouseArea {
                id: shutHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.runCmd("systemctl poweroff")
              }
            }
          }
        }
      }
    }
  }
}
