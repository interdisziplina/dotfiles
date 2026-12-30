#!/usr/bin/python3 -I
# For Sys.qml, only while pointing at the memory gauge: the app using the most memory.
# Prints its name and KiB, separated by a tab. An app is all processes running the same
# program, as browsers have dozens. Counted is what belongs to each process alone
# (resident without shared), otherwise shared parts would count once per process.
import os

PAGE = os.sysconf("SC_PAGE_SIZE") // 1024
SHARED = ("electron", "python", "node", "java", "bash", "sh", "perl", "ruby", "gjs")   # run many different apps
used, args = {}, {}
for pid in filter(str.isdigit, os.listdir("/proc")):
    try:
        exe = os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)")
        with open(f"/proc/{pid}/statm") as f:
            _, resident, shared, *_ = map(int, f.read().split())
        name = os.path.basename(exe)
        if name.rstrip("0123456789.") in SHARED:
            # Then the app is the file it was given; helpers of Electron name it nowhere, so
            # they count for the process that started them
            who = pid
            while True:
                with open(f"/proc/{who}/cmdline") as f:
                    words = f.read().split("\0")[1:]
                script = next((w for w in words if w.startswith("/") and not w.startswith("/proc")), "")
                with open(f"/proc/{who}/stat") as f:
                    parent = f.read().rpartition(")")[2].split()[1]
                if script or os.readlink(f"/proc/{parent}/exe") != exe:
                    break
                who = parent
            parts = [p for p in script.split("/") if p]
            if parts:
                name = parts[-2] if parts[-1] in ("app.asar", "app", "main.js", "index.js") and len(parts) > 1 else parts[-1]
    except (OSError, ValueError):
        continue        # gone meanwhile, or not ours
    used[name] = used.get(name, 0) + (resident - shared) * PAGE
if used:
    name = max(used, key=used.get)
    print(f"{name}\t{used[name]}")
