import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Scope {
  id: root
  property var theme: DefaultTheme {}
  property string font: "JetBrainsMono Nerd Font"
  property bool isOpen: false

  property var networks: []
  property string activeSsid: ""
  property string activeSignal: ""
  property string selectedSsid: ""
  property string passwordInput: ""
  property string statusMessage: ""
  property bool isScanning: false
  property bool isConnecting: false
  property bool showPassword: false

  IpcHandler {
    target: "wifi"
    function toggle(): void {
      root.isOpen = !root.isOpen;
      if (root.isOpen) {
        root.rescan();
      }
    }
  }

  function rescan() {
    root.isScanning = true;
    root.statusMessage = "Scanning for networks...";
    scanProc.running = true;
  }

  function connectToSsid(ssid, pass) {
    root.isConnecting = true;
    root.statusMessage = "Connecting to " + ssid + "...";
    if (pass && pass.length > 0) {
      connectProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", pass];
    } else {
      connectProc.command = ["nmcli", "dev", "wifi", "connect", ssid];
    }
    connectProc.running = true;
  }

  function disconnectCurrent() {
    root.statusMessage = "Disconnecting...";
    disconnectProc.running = true;
  }

  // Scan process
  Process {
    id: scanProc
    command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list 2>/dev/null | awk -F':' '$2 != \"\" && !seen[$2]++ {print $1 \"|\" $2 \"|\" $3 \"|\" $4}'"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        root.isScanning = false;
        const lines = text.trim().split("\n");
        const parsed = [];
        let currentSsid = "";
        let currentSig = "";

        for (let i = 0; i < lines.length; i++) {
          const l = lines[i].trim();
          if (!l) continue;
          const p = l.split("|");
          if (p.length >= 4) {
            const inUse = p[0].trim() === "*";
            const ssid = p[1].trim();
            const signal = parseInt(p[2].trim()) || 0;
            const sec = p[3].trim();

            if (inUse) {
              currentSsid = ssid;
              currentSig = signal + "%";
            }
            parsed.push({
              inUse: inUse,
              ssid: ssid,
              signal: signal,
              security: sec
            });
          }
        }
        root.networks = parsed;
        root.activeSsid = currentSsid;
        root.activeSignal = currentSig;
        if (currentSsid) {
          root.statusMessage = "Connected to " + currentSsid;
        } else {
          root.statusMessage = "Select a network to connect";
        }
      }
    }
  }

  // Connect process
  Process {
    id: connectProc
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        root.isConnecting = false;
        if (text.includes("successfully activated")) {
          root.statusMessage = "Connected!";
          root.selectedSsid = "";
          root.passwordInput = "";
          root.rescan();
        } else if (text.trim().length > 0) {
          root.statusMessage = text.trim();
        }
      }
    }
    stderr: StdioCollector {
      onStreamFinished: {
        root.isConnecting = false;
        if (text.trim().length > 0) {
          root.statusMessage = "Error: " + text.trim().split("\n")[0];
        }
      }
    }
  }

  // Disconnect process
  Process {
    id: disconnectProc
    command: ["sh", "-c", "nmcli dev disconnect $(nmcli -t -f DEVICE,TYPE dev | grep ':wifi' | cut -d: -f1 | head -1)"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        root.activeSsid = "";
        root.statusMessage = "Disconnected";
        root.rescan();
      }
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: wifiWindow
      required property var modelData
      screen: modelData

      visible: root.isOpen
      focusable: true
      color: "transparent"

      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "quickshell-wifi-panel"

      Shortcut {
        sequence: "Escape"
        onActivated: {
          root.isOpen = false;
          root.selectedSsid = "";
          root.passwordInput = "";
        }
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
        onClicked: {
          root.isOpen = false;
          root.selectedSsid = "";
          root.passwordInput = "";
        }
      }

      // The Popup Card anchored top-right with translucent gradient matching terminal
      Rectangle {
        id: card
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 44
        anchors.rightMargin: 12
        width: 380
        height: 520
        radius: 16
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

        // Consume clicks inside the card so backdrop doesn't close it
        MouseArea {
          anchors.fill: parent
          onClicked: event => event.accepted = true
        }

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: 16
          spacing: 12

          // --- HEADER ---
          RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
              text: "󰖩"
              color: root.theme.accentPrimary
              font.pixelSize: 18
              font.family: root.font
            }

            Text {
              text: "Wi-Fi Networks"
              color: root.theme.textPrimary
              font.pixelSize: 15
              font.family: root.font
              font.bold: true
              Layout.fillWidth: true
            }

            // Rescan button
            Rectangle {
              width: 30
              height: 30
              radius: 8
              color: rescanHover.containsMouse ? root.theme.bgHover : root.theme.bgSurface

              Text {
                anchors.centerIn: parent
                text: "󰑐"
                color: root.isScanning ? root.theme.accentPrimary : root.theme.textSecondary
                font.pixelSize: 14
                font.family: root.font

                RotationAnimation on rotation {
                  running: root.isScanning
                  from: 0
                  to: 360
                  duration: 800
                  loops: Animation.Infinite
                }
              }

              MouseArea {
                id: rescanHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.rescan()
              }
            }

            // Close button
            Rectangle {
              width: 30
              height: 30
              radius: 8
              color: closeHover.containsMouse ? root.theme.accentRed : root.theme.bgSurface

              Text {
                anchors.centerIn: parent
                text: "󰅖"
                color: closeHover.containsMouse ? "#ffffff" : root.theme.textMuted
                font.pixelSize: 14
                font.family: root.font
              }

              MouseArea {
                id: closeHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  root.isOpen = false;
                  root.selectedSsid = "";
                  root.passwordInput = "";
                }
              }
            }
          }

          // --- STATUS BAR / ACTIVE CONNECTION CARD ---
          Rectangle {
            Layout.fillWidth: true
            height: root.activeSsid !== "" ? 56 : 32
            radius: 10
            color: Qt.rgba(root.theme.bgSurface.r, root.theme.bgSurface.g, root.theme.bgSurface.b, 0.50)
            border.color: root.activeSsid !== "" ? root.theme.accentGreen : Qt.rgba(1, 1, 1, 0.10)
            border.width: 1

            RowLayout {
              anchors.fill: parent
              anchors.margins: 10
              spacing: 8

              Rectangle {
                width: 8
                height: 8
                radius: 4
                color: root.activeSsid !== "" ? root.theme.accentGreen : root.theme.accentOrange
              }

              Column {
                Layout.fillWidth: true
                spacing: 2
                visible: root.activeSsid !== ""

                Text {
                  text: root.activeSsid
                  color: root.theme.textPrimary
                  font.pixelSize: 13
                  font.family: root.font
                  font.bold: true
                  elide: Text.ElideRight
                  width: 220
                }
                Text {
                  text: "Connected (" + root.activeSignal + ")"
                  color: root.theme.accentGreen
                  font.pixelSize: 11
                  font.family: root.font
                }
              }

              Text {
                visible: root.activeSsid === ""
                text: root.statusMessage
                color: root.theme.textMuted
                font.pixelSize: 12
                font.family: root.font
                elide: Text.ElideRight
                Layout.fillWidth: true
              }

              // Disconnect button
              Rectangle {
                visible: root.activeSsid !== ""
                width: 80
                height: 28
                radius: 6
                color: disHover.containsMouse ? root.theme.accentRed : root.theme.bgBase
                border.color: root.theme.accentRed
                border.width: 1

                Text {
                  anchors.centerIn: parent
                  text: "Disconnect"
                  color: disHover.containsMouse ? "#ffffff" : root.theme.accentRed
                  font.pixelSize: 11
                  font.family: root.font
                }

                MouseArea {
                  id: disHover
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.disconnectCurrent()
                }
              }
            }
          }

          // --- NETWORK LIST ---
          ListView {
            id: wifiList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: root.networks

            delegate: Rectangle {
              id: itemDelegate
              required property var modelData
              required property int index

              width: wifiList.width
              height: root.selectedSsid === modelData.ssid ? 116 : 42
              radius: 10
              color: modelData.inUse ? Qt.rgba(root.theme.bgSelected.r, root.theme.bgSelected.g, root.theme.bgSelected.b, 0.65) : (itemHover.containsMouse ? Qt.rgba(root.theme.bgHover.r, root.theme.bgHover.r, root.theme.bgHover.r, 0.55) : Qt.rgba(root.theme.bgSurface.r, root.theme.bgSurface.g, root.theme.bgSurface.b, 0.40))
              border.color: root.selectedSsid === modelData.ssid ? root.theme.accentPrimary : Qt.rgba(1, 1, 1, 0.06)
              border.width: 1

              Behavior on height {
                NumberAnimation { duration: 150 }
              }

              ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                // Top row: SSID + Icons
                RowLayout {
                  Layout.fillWidth: true
                  spacing: 10

                  // Signal Icon
                  Text {
                    text: {
                      const s = itemDelegate.modelData.signal;
                      if (s >= 75) return "󰤨";
                      if (s >= 50) return "󰤥";
                      if (s >= 25) return "󰤢";
                      return "󰤟";
                    }
                    color: itemDelegate.modelData.inUse ? root.theme.accentGreen : root.theme.accentPrimary
                    font.pixelSize: 15
                    font.family: root.font
                  }

                  Text {
                    text: itemDelegate.modelData.ssid
                    color: itemDelegate.modelData.inUse ? root.theme.accentGreen : root.theme.textPrimary
                    font.pixelSize: 13
                    font.family: root.font
                    font.bold: itemDelegate.modelData.inUse
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                  }

                  // Lock icon
                  Text {
                    visible: itemDelegate.modelData.security !== "" && itemDelegate.modelData.security !== "--"
                    text: "󰌾"
                    color: root.theme.textMuted
                    font.pixelSize: 12
                    font.family: root.font
                  }

                  // Signal %
                  Text {
                    text: itemDelegate.modelData.signal + "%"
                    color: root.theme.textMuted
                    font.pixelSize: 11
                    font.family: root.font
                  }
                }

                // Inline Password Box (shown when selected and not active)
                ColumnLayout {
                  visible: root.selectedSsid === itemDelegate.modelData.ssid && !itemDelegate.modelData.inUse
                  Layout.fillWidth: true
                  spacing: 6

                  RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                      Layout.fillWidth: true
                      height: 32
                      radius: 6
                      color: root.theme.bgBase
                      border.color: pwdInput.activeFocus ? root.theme.accentPrimary : root.theme.bgBorder
                      border.width: 1

                      RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        TextInput {
                          id: pwdInput
                          Layout.fillWidth: true
                          color: root.theme.textPrimary
                          font.pixelSize: 12
                          font.family: root.font
                          echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                          clip: true
                          selectByMouse: true
                          text: root.passwordInput
                          onTextChanged: root.passwordInput = text
                          Keys.onReturnPressed: {
                            root.connectToSsid(itemDelegate.modelData.ssid, pwdInput.text);
                          }

                          Text {
                            anchors.fill: parent
                            text: "Enter password..."
                            color: root.theme.textMuted
                            font.pixelSize: 12
                            font.family: root.font
                            visible: pwdInput.text === "" && !pwdInput.activeFocus
                          }
                        }

                        // Toggle show/hide password
                        Text {
                          text: root.showPassword ? "󰈈" : "󰈉"
                          color: root.theme.textMuted
                          font.pixelSize: 13
                          font.family: root.font

                          MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.showPassword = !root.showPassword
                          }
                        }
                      }
                    }

                    // Connect button
                    Rectangle {
                      width: 72
                      height: 32
                      radius: 6
                      color: root.isConnecting ? root.theme.textMuted : (connHover.containsMouse ? root.theme.accentGreen : root.theme.accentPrimary)

                      Text {
                        anchors.centerIn: parent
                        text: root.isConnecting ? "..." : "Connect"
                        color: root.theme.bgBase
                        font.pixelSize: 11
                        font.family: root.font
                        font.bold: true
                      }

                      MouseArea {
                        id: connHover
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        enabled: !root.isConnecting
                        onClicked: {
                          root.connectToSsid(itemDelegate.modelData.ssid, root.passwordInput);
                        }
                      }
                    }
                  }
                }
              }

              // Click row to select
              MouseArea {
                id: itemHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                z: -1
                onClicked: {
                  if (itemDelegate.modelData.inUse) return;
                  if (root.selectedSsid === itemDelegate.modelData.ssid) {
                    root.selectedSsid = "";
                  } else {
                    root.selectedSsid = itemDelegate.modelData.ssid;
                    root.passwordInput = "";
                  }
                }
              }
            }
          }

          // --- FOOTER STATUS ---
          Text {
            Layout.fillWidth: true
            text: root.statusMessage
            color: root.statusMessage.startsWith("Error") ? root.theme.accentRed : root.theme.textMuted
            font.pixelSize: 11
            font.family: root.font
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
          }
        }
      }
    }
  }
}
