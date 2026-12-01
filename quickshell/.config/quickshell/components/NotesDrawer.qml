import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Scope {
  id: root
  property var theme: DefaultTheme {}
  property string font: "JetBrainsMono Nerd Font"
  property bool isOpen: false
  
  // Connect directly to your Obsidian Vault
  property string notesFilePath: Quickshell.env("HOME") + "/Documents/Obsidian/QuickNotes.md"

  IpcHandler {
    target: "notes"
    function toggle(): void { root.isOpen = !root.isOpen; }
    function close(): void { root.isOpen = false; }
    function open(): void { root.isOpen = true; }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: drawerWindow
      required property var modelData
      screen: modelData

      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: root.isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
      WlrLayershell.namespace: "quickshell-notes"

      Shortcut {
        sequence: "Escape"
        onActivated: root.isOpen = false
      }

      anchors {
        top: true
        bottom: true
        right: true
      }

      width: 400
      color: "transparent"
      visible: xOffset < width

      // Sliding animation
      property real xOffset: root.isOpen ? 0 : width
      Behavior on xOffset {
        NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
      }

      // Invisible backdrop to close when clicking outside
      MouseArea {
        parent: drawerWindow.contentItem
        anchors.fill: parent
        anchors.rightMargin: drawerWindow.width
        visible: root.isOpen
        onClicked: root.isOpen = false
      }

      Rectangle {
        id: drawerBody
        width: 380
        height: parent.height - 20
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 10
        x: drawerWindow.xOffset

        radius: 16
        color: Qt.rgba(root.theme.bgBase.r, root.theme.bgBase.g, root.theme.bgBase.b, 0.95)
        border.color: root.theme.bgBorder
        border.width: 1

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: 18
          spacing: 14

          RowLayout {
            Layout.fillWidth: true
            
            Text {
              text: "󱞁 Quick Notes"
              color: root.theme.accentPrimary
              font.family: root.font
              font.bold: true
              font.pixelSize: 18
            }
            Item { Layout.fillWidth: true }
            
            // Open in Obsidian button
            Rectangle {
              width: 32; height: 32; radius: 16
              color: obsHover.containsMouse ? root.theme.bgHover : "transparent"
              Text {
                anchors.centerIn: parent
                text: "󰎞"
                color: obsHover.containsMouse ? root.theme.accentPrimary : root.theme.textPrimary
                font.family: root.font
                font.pixelSize: 16
              }
              MouseArea {
                id: obsHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  root.isOpen = false;
                  obsidianProc.running = true;
                }
              }
            }

            Rectangle {
              width: 32; height: 32; radius: 16
              color: closeHover.containsMouse ? root.theme.bgHover : "transparent"
              Text {
                anchors.centerIn: parent
                text: "󰅖"
                color: root.theme.textPrimary
                font.family: root.font
                font.pixelSize: 16
              }
              MouseArea {
                id: closeHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.isOpen = false
              }
            }
          }

          Rectangle {
            Layout.fillWidth: true
            height: 1
            color: root.theme.bgBorder
          }

          ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            TextArea {
              id: noteEditor
              wrapMode: TextArea.Wrap
              font.family: root.font
              font.pixelSize: 14
              color: root.theme.textPrimary
              placeholderText: "Jot something down...\n(Saves automatically to Obsidian)"
              placeholderTextColor: root.theme.textMuted
              background: Item {} // transparent background

              // Every time text changes, wait 1 second then save
              onTextChanged: saveTimer.restart()
            }
          }
        }
      }

      // Auto-save debouncer timer
      Timer {
        id: saveTimer
        interval: 1000
        repeat: false
        onTriggered: {
          saveProc.inputData = noteEditor.text;
          saveProc.running = true;
        }
      }

      // Process to write file
      Process {
        id: saveProc
        property string inputData: ""
        command: ["sh", "-c", "cat > '" + root.notesFilePath + "' << 'EOF'\n" + inputData + "\nEOF"]
        running: false
      }

      // Process to read file when drawer opens
      Process {
        id: loadProc
        command: ["sh", "-c", "touch '" + root.notesFilePath + "' && cat '" + root.notesFilePath + "'"]
        running: false
        stdout: StdioCollector {
          onStreamFinished: {
            if (text !== noteEditor.text) {
              noteEditor.text = text;
            }
          }
        }
      }

      // Load content when window opens
      Connections {
        target: root
        function onIsOpenChanged() {
          if (root.isOpen) {
            loadProc.running = true;
          }
        }
      }

      // Launch obsidian proc
      Process {
        id: obsidianProc
        command: ["obsidian"]
        running: false
      }
    }
  }
}
