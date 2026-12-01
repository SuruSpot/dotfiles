pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property list<string> wallpapers: []
  property string currentWallpaper: ""
  property string backend: "awww"

  // Scan wallpaper directories
  Process {
    id: scanner
    command: ["sh", "-c",
      "find ~/Pictures/Wallpapers ~/Pictures -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | sort -u | head -200"
    ]
    running: false
    stdout: SplitParser {
      onRead: data => {
        const path = data.trim();
        if (path !== "") {
          root.wallpapers = [...root.wallpapers, path];
        }
      }
    }
  }

  // Load saved wallpaper path
  FileView {
    id: configFile
    path: Quickshell.env("HOME") + "/.config/quickshell/wallpaper.conf"
    onTextChanged: {
      const saved = configFile.text().trim();
      if (saved !== "") root.currentWallpaper = saved;
    }
  }

  Component.onCompleted: {
    scanner.running = true;
  }

  function rescan() {
    wallpapers = [];
    scanner.running = true;
  }

  function setWallpaper(path) {
    currentWallpaper = path;

    // Change wallpaper smoothly with awww if available, or swaybg fallback
    setProcess.command = ["sh", "-c",
      'if command -v awww >/dev/null 2>&1; then ' +
      '  awww img "$1" --transition-type grow --transition-pos center --transition-duration 1; ' +
      'elif command -v swww >/dev/null 2>&1; then ' +
      '  swww img "$1" --transition-type grow --transition-pos center --transition-duration 1; ' +
      'else ' +
      '  pkill -9 swaybg 2>/dev/null; swaybg -i "$1" -m fill >/dev/null 2>&1 & ' +
      'fi; ' +
      'sh "$HOME/.config/quickshell/theme-switcher/wallpaper-theme/set.sh" "$1"',
      "sh", path
    ];
    setProcess.running = true;

    // Save to config
    saveProcess.command = ["sh", "-c", 'printf "%s" "$1" > "$HOME/.config/quickshell/wallpaper.conf"', "sh", path];
    saveProcess.running = true;
  }

  Process {
    id: setProcess
    command: []
    running: false
  }

  Process {
    id: saveProcess
    command: []
    running: false
  }
}
