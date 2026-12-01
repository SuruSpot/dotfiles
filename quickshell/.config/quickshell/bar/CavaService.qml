pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
  id: root

  property int barCount: 10
  property var levels: {
    const arr = [];
    for (let i = 0; i < barCount; i++) arr.push(0.0);
    return arr;
  }

  property bool isAudioPlaying: {
    const players = Mpris.players.values;
    if (!players || players.length === 0) return false;
    for (let i = 0; i < players.length; i++) {
      if (players[i].playbackState === MprisPlaybackState.Playing) return true;
    }
    return false;
  }

  Process {
    id: cavaProc
    running: root.isAudioPlaying
    command: [
      "bash", "-c",
      "cava -p <(printf '[general]\\nbars = " + root.barCount + "\\nframerate = 30\\nsensitivity = 140\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 100\\nbar_delimiter = 59\\n')"
    ]

    stdout: SplitParser {
      onRead: data => {
        const str = data.trim();
        if (!str) return;
        const parts = str.split(";");
        const count = Math.min(parts.length, root.barCount);
        const newLevels = [];
        for (let i = 0; i < root.barCount; i++) {
          const val = i < count ? (parseInt(parts[i]) || 0) : 0;
          newLevels.push(Math.max(0.0, Math.min(1.0, val / 100.0)));
        }
        root.levels = newLevels;
      }
    }
  }

  onIsAudioPlayingChanged: {
    if (!isAudioPlaying) {
      const arr = [];
      for (let i = 0; i < barCount; i++) arr.push(0.0);
      root.levels = arr;
    }
  }
}
