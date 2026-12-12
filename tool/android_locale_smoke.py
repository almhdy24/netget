"""Exercise the signed app with Android Accessibility's real view hierarchy."""

import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path


PACKAGE = "com.elmahdi.netget"
ACTIVITY = f"{PACKAGE}/.MainActivity"
OUTPUT = Path(sys.argv[1])
OUTPUT.mkdir(parents=True, exist_ok=True)


def adb(*args):
    return subprocess.check_output(["adb", *args], timeout=20)


def snapshot(name):
    (OUTPUT / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))


def find_label(label, tap=False, scroll=False):
    for attempt in range(6):
        try:
            adb("shell", "uiautomator", "dump", "/sdcard/netget-view.xml")
            xml = adb("exec-out", "cat", "/sdcard/netget-view.xml")
            (OUTPUT / "last-view.xml").write_bytes(xml)
            for node in ET.fromstring(xml).iter("node"):
                labels = (node.get("text", ""), node.get("content-desc", ""))
                if any(label in value.splitlines() for value in labels):
                    if tap:
                        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.attrib["bounds"]))
                        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))
                    return
        except (subprocess.CalledProcessError, ET.ParseError):
            pass
        if scroll and attempt < 4:
            adb("shell", "input", "swipe", "360", "1030", "360", "390", "350")
        time.sleep(1)
    raise AssertionError(f"Could not find {label!r}")


try:
    adb("shell", "wm", "size", "720x1280")
    adb("shell", "wm", "density", "320")
    adb("shell", "input", "keyevent", "82")
    adb("shell", "am", "start", "-W", "-n", ACTIVITY)
    find_label("No thanks", tap=True)
    find_label("Add URL")
    snapshot("english-home")
    find_label("Settings", tap=True)
    find_label("Language", tap=True, scroll=True)
    find_label("System default", tap=True)
    find_label("العربية", tap=True)
    find_label("لغة التطبيق")
    snapshot("arabic-language")
    adb("shell", "am", "force-stop", PACKAGE)
    adb("shell", "am", "start", "-W", "-n", ACTIVITY)
    find_label("إضافة رابط")
    snapshot("arabic-home-after-restart")
    print("Installed signed APK, switched to Arabic, and confirmed persistence after force-stop.")
except Exception:
    snapshot("failure")
    raise
