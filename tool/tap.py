"""Taps the first thing on the emulator screen whose text or label contains the given words."""
import re
import subprocess
import sys
import time

want = sys.argv[1].lower()
for attempt in range(4):
    subprocess.run(["adb", "shell", "uiautomator", "dump", "/sdcard/ui.xml"], capture_output=True)
    xml = subprocess.run(["adb", "shell", "cat", "/sdcard/ui.xml"], capture_output=True, text=True).stdout
    nodes = []
    for node in re.findall(r"<node [^>]*>", xml):
        labels = [l.lower().replace("&#10;", "\n") for l in re.findall(r'(?:text|content-desc)="([^"]*)"', node)]
        lines = [x.strip() for l in labels for x in l.split("\n")]
        b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node)
        if b:
            nodes.append((lines, " ".join(labels), b))
    # Exact words first, then any label that contains the words.
    pick = next((n for n in nodes if want in n[0]), None) or next((n for n in nodes if want in n[1]), None)
    if pick:
        x1, y1, x2, y2 = map(int, pick[2].groups())
        x, y = (x1 + x2) // 2, (y1 + y2) // 2
        print(f"tap '{want}' at {x},{y}")
        subprocess.run(["adb", "shell", "input", "tap", str(x), str(y)])
        sys.exit(0)
    time.sleep(2)
print(f"NOT FOUND: '{want}'")
with open("phone-test/not_found.txt", "a") as f:
    f.write(want + "\n")
