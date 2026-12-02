#!/usr/bin/env python3
"""
MUSE - Terminal Chat
====================
Paste this file + muse.bat into C:\\Users\\YourName
Open cmd, type: muse
Press Enter. Chat with Muse in your terminal.

No manual files. You just type, Muse answers.
The prompts are automatic:
  Me:   <you type here>
  Muse: <answer appears here>

How it talks to Muse (so you know what is happening):
  This terminal writes your messages to a hidden file
  .muse-chat.txt in this same folder. Muse in the cloud
  checks that file over Tailscale + SSH every ~5 seconds
  and writes its answer back to the same file.
  This app watches that file locally every 1 second and
  prints the answer. You never open the file yourself.
  Answers take ~5-10 seconds. Laptop must be on,
  Tailscale connected, SSH up.
"""
import os
import sys
import time
from pathlib import Path

# Enable ANSI colours on Windows cmd
if os.name == "nt":
    try:
        os.system("")
    except OSError:
        pass

CYAN = "\033[96m"
GREEN = "\033[92m"
YELLOW = "\033[93m"
MAGENTA = "\033[95m"
DIM = "\033[90m"
BOLD = "\033[1m"
RESET = "\033[0m"

BASE = Path(__file__).resolve().parent
CHAT_FILE = BASE / ".muse-chat.txt"

BANNER = r"""
  __  __ _   _ ____  _____
 |  \/  | | | / ___|| ____|
 | |\/| | | | \___ \|  _|
 | |  | | |_| |___) | |___
 |_|  |_|\___/|____/|_____|

  Muse Terminal Chat  -  type, press Enter, Muse answers
"""

def read_chat():
    try:
        return CHAT_FILE.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return ""

def append_line(line):
    with open(CHAT_FILE, "a", encoding="utf-8") as f:
        f.write(line + "\n")

def last_muse_answer(content):
    """Return the last Muse: line after the last Me: line, or None."""
    lines = [l for l in content.splitlines() if l.strip()]
    me_pos = -1
    for i, l in enumerate(lines):
        if l.strip().lower().startswith("me:"):
            me_pos = i
    if me_pos < 0:
        return None
    for l in lines[me_pos+1:]:
        if l.strip().lower().startswith("muse:"):
            return l.strip()
    return None

def main():
    print(f"{CYAN}{BOLD}{BANNER}{RESET}")
    print(f"{DIM}Connected via Tailscale + SSH  |  Type /exit to quit  |  /clear to start fresh{RESET}")
    print(f"{DIM}{'-'*60}{RESET}")
    if not CHAT_FILE.exists():
        append_line("Muse: Hi, I am Muse. Ask me anything in this terminal.")
    past = read_chat().strip()
    if past:
        for line in past.splitlines():
            if line.lower().startswith("muse:"):
                print(f"{CYAN}{BOLD}Muse:{RESET} {line[5:].strip()}")
            elif line.lower().startswith("me:"):
                print(f"{GREEN}{BOLD}Me:{RESET} {line[3:].strip()}")
    print(f"{DIM}{'-'*60}{RESET}")

    while True:
        try:
            q = input(f"{GREEN}{BOLD}Me: {RESET}").strip()
        except (KeyboardInterrupt, EOFError):
            print(f"\n{MAGENTA}Muse: Bye for now.{RESET}")
            break
        if not q:
            continue
        if q.lower() in ("/exit", "exit", "quit"):
            print(f"{CYAN}{BOLD}Muse:{RESET} Bye for now.")
            break
        if q.lower() == "/clear":
            CHAT_FILE.write_text("Muse: Hi, I am Muse. Ask me anything in this terminal.\n", encoding="utf-8")
            print(f"{CYAN}{BOLD}Muse:{RESET} Hi, I am Muse. Ask me anything in this terminal.")
            continue
        append_line(f"Me: {q}")
        print(f"{DIM}Muse is thinking...{RESET}", flush=True)
        waited = 0
        answered = False
        while waited < 120:
            time.sleep(1)
            waited += 1
            ans = last_muse_answer(read_chat())
            if ans:
                print(f"{CYAN}{BOLD}Muse:{RESET} {ans[5:].strip()}", flush=True)
                answered = True
                break
            if waited == 30:
                print(f"{DIM}... still waiting, Muse should answer soon ...{RESET}", flush=True)
        if not answered:
            print(f"{YELLOW}Muse: (no answer yet - check Tailscale / SSH, and that Muse is watching){RESET}", flush=True)

if __name__ == "__main__":
    main()
