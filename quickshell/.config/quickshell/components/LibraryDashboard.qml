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
  
  property var filesList: []

  IpcHandler {
    target: "library"
    function toggle(): void {
      root.isOpen = !root.isOpen;
      if (root.isOpen) scanLibrary();
    }
  }

  function scanLibrary() {
    scanProc.running = true;
  }

  Process {
    id: scanProc
    command: ["sh", "-c", "find ~/Documents/Manga ~/Documents/Books -type f -name '*.cbz' -o -name '*.cbr' -o -name '*.epub' -o -name '*.pdf' 2>/dev/null | sort"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        if (!text) {
           root.filesList = [];
           return;
        }
        const lines = text.trim().split("\n");
        const out = [];
        for (let i = 0; i < lines.length; i++) {
          if (!lines[i]) continue;
          const path = lines[i];
          const parts = path.split("/");
          const filename = parts[parts.length - 1];
          const type = path.includes("Manga") ? "Manga" : "Book";
          const ext = filename.split(".").pop().toLowerCase();
          out.push({ path: path, name: filename, type: type, ext: ext });
        }
        root.filesList = out;
      }
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: libWindow
      required property var modelData
      screen: modelData

      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: root.isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
      WlrLayershell.namespace: "quickshell-library"

      Shortcut {
        sequence: "Escape"
        onActivated: root.isOpen = false
      }

      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      visible: root.isOpen

      // Dim backdrop
      MouseArea {
        anchors.fill: parent
        onClicked: root.isOpen = false
        
        Rectangle {
          anchors.fill: parent
          color: Qt.rgba(0, 0, 0, 0.4)
          opacity: root.isOpen ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: 250 } }
        }
      }

      Rectangle {
        width: 700
        height: 500
        anchors.centerIn: parent
        radius: 16
        color: Qt.rgba(root.theme.bgBase.r, root.theme.bgBase.g, root.theme.bgBase.b, 0.95)
        border.color: root.theme.bgBorder
        border.width: 1

        MouseArea {
          anchors.fill: parent
          onClicked: event => event.accepted = true // prevent closing
        }

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: 20
          spacing: 16

          RowLayout {
            Layout.fillWidth: true
            Text {
              text: "󰂺 Library"
              color: root.theme.accentPrimary
              font.family: root.font
              font.bold: true
              font.pixelSize: 22
            }
            Item { Layout.fillWidth: true }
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

          Rectangle { Layout.fillWidth: true; height: 1; color: root.theme.bgBorder }

          ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ListView {
              id: libraryList
              width: parent.width
              model: root.filesList
              spacing: 8
              
              delegate: Rectangle {
                width: ListView.view.width
                height: 60
                radius: 8
                color: itemHover.containsMouse ? root.theme.bgHover : root.theme.bgSurface
                
                RowLayout {
                  anchors.fill: parent
                  anchors.margins: 12
                  spacing: 12
                  
                  Text {
                    text: modelData.type === "Manga" ? "󰷉" : "󰂺"
                    color: modelData.type === "Manga" ? root.theme.accentOrange : root.theme.accentCyan
                    font.family: root.font
                    font.pixelSize: 24
                  }
                  
                  ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                      text: modelData.name
                      color: root.theme.textPrimary
                      font.family: root.font
                      font.bold: true
                      font.pixelSize: 14
                      elide: Text.ElideRight
                      Layout.fillWidth: true
                    }
                    Text {
                      text: modelData.path
                      color: root.theme.textMuted
                      font.family: root.font
                      font.pixelSize: 10
                      elide: Text.ElideRight
                      Layout.fillWidth: true
                    }
                  }
                }
                
                MouseArea {
                  id: itemHover
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                     const sizeMove = " & sleep 0.6 && hyprctl dispatch resizeactive exact 35% 100% && hyprctl dispatch moveactive exact 65% 0";
                     if (modelData.ext === "epub") {
                         launcher.command = ["sh", "-c", "foliate '" + modelData.path + "'" + sizeMove];
                     } else {
                         launcher.command = ["sh", "-c", "zathura '" + modelData.path + "'" + sizeMove];
                     }
                     launcher.running = true;
                     root.isOpen = false;
                  }
                }
              }

              Text {
                anchors.centerIn: parent
                visible: root.filesList.length === 0
                text: "No books or manga found in ~/Documents/Manga or ~/Documents/Books\nAdd some .epub, .pdf, .cbz, or .cbr files there!"
                color: root.theme.textMuted
                font.family: root.font
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
              }
            }
          }
        }
      }
      
      Process {
        id: launcher
        command: []
        running: false
      }
    }
  }
}
