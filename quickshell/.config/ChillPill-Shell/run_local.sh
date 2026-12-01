#!/bin/bash
python3 ~/.config/ChillPill-Shell/scripts/apply_pywal.py
export LD_LIBRARY_PATH="$HOME/.config/ChillPill-Shell/build:$LD_LIBRARY_PATH"
export QML_IMPORT_PATH="$HOME/.config/ChillPill-Shell/qml:$QML_IMPORT_PATH"
exec qs -p "$HOME/.config/ChillPill-Shell/qml"
