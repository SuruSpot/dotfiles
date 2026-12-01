#!/usr/bin/env python3
import json
import os
import sys
import time

STATE_FILE = os.path.expanduser("~/.cache/pomodoro_state.json")
WORK_DURATION = 25 * 60
BREAK_DURATION = 5 * 60

def load_state():
    if not os.path.exists(STATE_FILE):
        return {"status": "stopped", "end_time": 0, "remaining": 0, "type": "work"}
    try:
        with open(STATE_FILE, 'r') as f:
            return json.load(f)
    except:
        return {"status": "stopped", "end_time": 0, "remaining": 0, "type": "work"}

def save_state(state):
    with open(STATE_FILE, 'w') as f:
        json.dump(state, f)

def notify(title, msg):
    os.system(f"notify-send '{title}' '{msg}' -i time")

def format_time(seconds):
    if seconds < 0:
        seconds = 0
    m, s = divmod(int(seconds), 60)
    return f"{m:02d}:{s:02d}"

def do_status():
    state = load_state()
    now = time.time()
    
    status = state["status"]
    
    if status == "stopped":
        print(json.dumps({"text": "🍅", "tooltip": "Pomodoro Timer (Stopped)", "class": "stopped"}))
        return
        
    if status == "paused":
        icon = "🍅" if state["type"] == "work" else "☕"
        text = f"{icon} {format_time(state['remaining'])}"
        print(json.dumps({"text": text, "tooltip": "Paused", "class": "paused"}))
        return
        
    # Running
    remaining = state["end_time"] - now
    if remaining <= 0:
        # Time is up!
        if state["type"] == "work":
            notify("Pomodoro", "Work session complete! Time for a break.")
            state = {"status": "stopped", "end_time": 0, "remaining": 0, "type": "break"}
        else:
            notify("Pomodoro", "Break over! Back to work.")
            state = {"status": "stopped", "end_time": 0, "remaining": 0, "type": "work"}
        save_state(state)
        print(json.dumps({"text": "🍅" if state["type"] == "work" else "☕", "tooltip": "Ready", "class": "stopped"}))
        return

    icon = "🍅" if state["type"] == "work" else "☕"
    text = f"{icon} {format_time(remaining)}"
    tooltip = "Work time" if state["type"] == "work" else "Break time"
    print(json.dumps({"text": text, "tooltip": tooltip, "class": state["type"]}))

def do_toggle():
    state = load_state()
    now = time.time()
    
    if state["status"] == "stopped":
        # Start
        duration = WORK_DURATION if state["type"] == "work" else BREAK_DURATION
        state["status"] = "running"
        state["end_time"] = now + duration
    elif state["status"] == "running":
        # Pause
        state["status"] = "paused"
        state["remaining"] = max(0, state["end_time"] - now)
    elif state["status"] == "paused":
        # Resume
        state["status"] = "running"
        state["end_time"] = now + state["remaining"]
        
    save_state(state)

def do_reset():
    state = {"status": "stopped", "end_time": 0, "remaining": 0, "type": "work"}
    save_state(state)

def do_skip():
    state = load_state()
    now = time.time()
    if state["type"] == "work":
        state["type"] = "break"
        duration = BREAK_DURATION
    else:
        state["type"] = "work"
        duration = WORK_DURATION
        
    if state["status"] == "running":
        state["end_time"] = now + duration
    elif state["status"] == "paused":
        state["remaining"] = duration
    # if stopped, type is just updated
    save_state(state)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(1)
        
    cmd = sys.argv[1]
    if cmd == "status":
        do_status()
    elif cmd == "toggle":
        do_toggle()
    elif cmd == "reset":
        do_reset()
    elif cmd == "skip":
        do_skip()
