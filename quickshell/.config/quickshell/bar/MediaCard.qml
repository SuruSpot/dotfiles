import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

Scope {
  id: root
  property var theme: DefaultTheme {}
  property string font: "JetBrainsMono Nerd Font"
  property bool isOpen: false
  property real currentPosition: 0

  property var player: {
    const players = Mpris.players.values;
    if (!players || players.length === 0) return null;
    for (let i = 0; i < players.length; i++) {
      if (players[i].playbackState === MprisPlaybackState.Playing) return players[i];
    }
    return players[0];
  }

  // Whether this player reports valid length
  property bool hasLength: root.player && root.player.lengthSupported && root.player.length > 1.0

  // Auto-updating live playback position timer
  Timer {
    interval: 500
    running: root.isOpen && root.player && root.player.playbackState === MprisPlaybackState.Playing
    repeat: true
    onTriggered: {
      if (root.player) {
        root.currentPosition = root.player.position;
      }
    }
  }

  Connections {
    target: root.player ? root.player : null
    function onPositionChanged() {
      if (root.player) root.currentPosition = root.player.position;
    }
    function onTrackTitleChanged() {
      if (root.player) root.currentPosition = root.player.position || 0;
    }
    function onPlaybackStateChanged() {
      if (root.player) root.currentPosition = root.player.position || 0;
    }
  }

  IpcHandler {
    target: "media"
    function toggle(): void {
      root.isOpen = !root.isOpen;
      if (root.isOpen && root.player) {
        root.currentPosition = root.player.position || 0;
      }
    }
  }

  function formatTime(sec) {
    if (sec === undefined || sec === null || isNaN(sec) || sec < 0) return "00:00";
    // Clamp to reasonable range (MPRIS sometimes gives microseconds)
    let s = sec;
    if (s > 360000) s = s / 1000000; // Probably microseconds, convert
    const minutes = Math.floor(s / 60);
    const seconds = Math.floor(s % 60);
    return (minutes < 10 ? "0" : "") + minutes + ":" + (seconds < 10 ? "0" : "") + seconds;
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: mediaWindow
      required property var modelData
      screen: modelData

      visible: root.isOpen && root.player !== null
      focusable: true
      color: "transparent"

      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "quickshell-media"

      exclusionMode: ExclusionMode.Ignore

      anchors {
        top: true
        left: true
        bottom: true
        right: true
      }

      // Dim backdrop - click to close
      MouseArea {
        anchors.fill: parent
        onClicked: root.isOpen = false
      }

      // Floating Media Card
      Rectangle {
        id: card
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 34
        width: 420
        height: 210
        radius: 20

        gradient: Gradient {
          GradientStop {
            position: 0.0
            color: Qt.rgba(root.theme.bgBase.r + 0.06, root.theme.bgBase.g + 0.06, root.theme.bgBase.b + 0.06, 0.92)
          }
          GradientStop {
            position: 1.0
            color: Qt.rgba(root.theme.bgBase.r, root.theme.bgBase.g, root.theme.bgBase.b, 0.82)
          }
        }
        border.color: Qt.rgba(1, 1, 1, 0.12)
        border.width: 1

        // Prevent clicks from going through to the backdrop
        MouseArea {
          anchors.fill: parent
          onClicked: event => event.accepted = true
        }

        // Cava visualizer bars along the bottom of the card
        Row {
          anchors.bottom: parent.bottom
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottomMargin: 2
          anchors.leftMargin: 20
          anchors.rightMargin: 20
          height: 28
          spacing: 2

          Repeater {
            model: CavaService.levels.length

            Rectangle {
              required property int index
              width: (card.width - 40 - (CavaService.levels.length - 1) * 2) / CavaService.levels.length
              height: Math.max(2, CavaService.levels[index] * 28)
              anchors.bottom: parent.bottom
              radius: 1
              color: Qt.rgba(
                root.theme.accentPrimary.r,
                root.theme.accentPrimary.g,
                root.theme.accentPrimary.b,
                0.25 + CavaService.levels[index] * 0.3
              )

              Behavior on height {
                SmoothedAnimation { velocity: 180 }
              }
            }
          }
        }

        RowLayout {
          anchors.fill: parent
          anchors.margins: 16
          anchors.bottomMargin: 20
          spacing: 16

          // Left: Vinyl Record with properly clipped circular album art
          Item {
            Layout.preferredWidth: 148
            Layout.preferredHeight: 148
            Layout.alignment: Qt.AlignVCenter

            // Vinyl disc body
            Rectangle {
              id: vinylDisc
              anchors.centerIn: parent
              width: 140; height: 140; radius: 70
              color: "#111114"
              border.color: "#2a2a32"
              border.width: 2

              RotationAnimation on rotation {
                running: root.player && root.player.playbackState === MprisPlaybackState.Playing
                from: 0; to: 360
                duration: 7000
                loops: Animation.Infinite
              }

              // Groove rings
              Rectangle {
                anchors.centerIn: parent
                width: 116; height: 116; radius: 58
                color: "transparent"; border.color: "#1a1a22"; border.width: 1
              }
              Rectangle {
                anchors.centerIn: parent
                width: 92; height: 92; radius: 46
                color: "transparent"; border.color: "#222230"; border.width: 1
              }

              // Circular album art — properly clipped
              Item {
                id: artContainer
                anchors.centerIn: parent
                width: 56; height: 56

                Image {
                  id: albumArt
                  anchors.fill: parent
                  source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                  fillMode: Image.PreserveAspectCrop
                  visible: false
                  smooth: true
                }

                Rectangle {
                  id: artMask
                  anchors.fill: parent
                  radius: 28
                  visible: false
                  color: "white"
                }

                OpacityMask {
                  anchors.fill: parent
                  source: albumArt
                  maskSource: artMask
                  visible: albumArt.status === Image.Ready
                }

                Text {
                  anchors.centerIn: parent
                  text: "󰝚"
                  color: root.theme.accentPrimary
                  font.pixelSize: 22
                  font.family: root.font
                  visible: !root.player || !root.player.trackArtUrl || albumArt.status !== Image.Ready
                }
              }

              // Center spindle hole
              Rectangle {
                anchors.centerIn: parent
                width: 10; height: 10; radius: 5
                color: "#111114"
                border.color: "#2a2a32"
                border.width: 1
              }
            }
          }

          // Right: Track Info + Controls + Scrubber
          ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            Item { Layout.fillHeight: true }

            // Track Title
            Text {
              Layout.fillWidth: true
              text: root.player ? (root.player.trackTitle || "Nothing Playing") : "No Media"
              color: root.theme.textPrimary
              font.pixelSize: 15
              font.family: root.font
              font.bold: true
              elide: Text.ElideRight
              maximumLineCount: 1
            }

            // Artist
            Text {
              Layout.fillWidth: true
              text: root.player ? (root.player.trackArtist || "Unknown Artist") : "Offline"
              color: root.theme.accentPrimary
              font.pixelSize: 11
              font.family: root.font
              elide: Text.ElideRight
              maximumLineCount: 1
            }

            Item { height: 6 }

            // Progress bar — only if player supports length
            Item {
              id: progressContainer
              Layout.fillWidth: true
              height: 4
              visible: root.hasLength

              Rectangle {
                anchors.fill: parent
                radius: 2
                color: Qt.rgba(1, 1, 1, 0.10)

                Rectangle {
                  height: parent.height
                  radius: 2
                  color: root.theme.accentPrimary
                  width: {
                    if (!root.hasLength) return 0;
                    const len = root.player.length;
                    const pos = root.currentPosition;
                    if (len <= 0 || pos < 0) return 0;
                    return Math.min(parent.width, parent.width * (pos / len));
                  }

                  Behavior on width { SmoothedAnimation { velocity: 120 } }
                }
              }

              MouseArea {
                anchors.fill: parent
                anchors.topMargin: -8
                anchors.bottomMargin: -8
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                  if (root.hasLength && root.player.length > 0) {
                    const frac = Math.max(0, Math.min(1, mouse.x / progressContainer.width));
                    root.player.position = frac * root.player.length;
                    root.currentPosition = root.player.position;
                  }
                }
              }
            }

            // Time labels — only if player supports length
            RowLayout {
              Layout.fillWidth: true
              spacing: 0
              visible: root.hasLength

              Text {
                text: root.formatTime(root.currentPosition)
                color: root.theme.textMuted
                font.pixelSize: 9
                font.family: root.font
              }
              Item { Layout.fillWidth: true }
              Text {
                text: root.player ? root.formatTime(root.player.length) : "00:00"
                color: root.theme.textMuted
                font.pixelSize: 9
                font.family: root.font
              }
            }

            // Elapsed time only (for streams/YouTube with no length)
            Text {
              Layout.alignment: Qt.AlignHCenter
              visible: !root.hasLength && root.player !== null
              text: "⏱ " + root.formatTime(root.currentPosition)
              color: root.theme.textMuted
              font.pixelSize: 10
              font.family: root.font
            }

            Item { height: 2 }

            // Playback Controls
            RowLayout {
              Layout.alignment: Qt.AlignHCenter
              spacing: 14

              // Previous
              Rectangle {
                width: 32; height: 32; radius: 16
                color: prevHover.containsMouse ? root.theme.bgHover : Qt.rgba(1, 1, 1, 0.05)
                Text { anchors.centerIn: parent; text: "󰒮"; color: root.theme.textPrimary; font.pixelSize: 14; font.family: root.font }
                MouseArea {
                  id: prevHover
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: if (root.player) root.player.previous()
                }
              }

              // Play/Pause
              Rectangle {
                width: 40; height: 40; radius: 20
                color: playHover.containsMouse ? Qt.lighter(root.theme.accentPrimary, 1.15) : root.theme.accentPrimary
                Text {
                  anchors.centerIn: parent
                  text: root.player && root.player.playbackState === MprisPlaybackState.Playing ? "󰏤" : "󰐊"
                  color: root.theme.bgBase
                  font.pixelSize: 18
                  font.family: root.font
                }
                MouseArea {
                  id: playHover
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: if (root.player) root.player.togglePlaying()
                }
              }

              // Next
              Rectangle {
                width: 32; height: 32; radius: 16
                color: nextHover.containsMouse ? root.theme.bgHover : Qt.rgba(1, 1, 1, 0.05)
                Text { anchors.centerIn: parent; text: "󰒭"; color: root.theme.textPrimary; font.pixelSize: 14; font.family: root.font }
                MouseArea {
                  id: nextHover
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: if (root.player) root.player.next()
                }
              }
            }

            Item { Layout.fillHeight: true }
          }
        }
      }
    }
  }
}
