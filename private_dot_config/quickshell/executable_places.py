#!/usr/bin/python3 -I
# For Places.qml: recently used files and folders, and the apps that can open them.
# Reads the desktop's list of recent files and zoxide's list of folders; changes neither.
import json, os, subprocess, sys
from urllib.parse import unquote, urlsplit
from gi.repository import Gio, GLib

LIMIT = 500
places = {}     # path -> [last used (unix time), zoxide score, mime type]


def note(path, time=0, score=0, mime=""):
    p = places.setdefault(path, [0, 0, ""])
    p[0], p[1], p[2] = max(p[0], time), max(p[1], score), p[2] or mime


book = GLib.BookmarkFile()
try:
    book.load_from_file(os.path.join(GLib.get_user_data_dir(), "recently-used.xbel"))
    uris = book.get_uris()
    uris = uris[0] if isinstance(uris, tuple) else uris
except GLib.Error:
    uris = []
for uri in uris:
    u = urlsplit(uri)
    if u.scheme != "file":
        continue
    path = unquote(u.path).rstrip("/")
    try:
        time, mime = book.get_modified_date_time(uri).to_unix(), book.get_mime_type(uri)
        time = max(time, book.get_visited_date_time(uri).to_unix())
    except (GLib.Error, AttributeError):
        time, mime = 0, ""
    note(path, time, mime=mime)
    note(os.path.dirname(path), time)       # a folder with a recent file is a recent folder

for path in sys.argv[1:]:                   # opened from the launcher itself
    note(path)

try:
    out = subprocess.run(["zoxide", "query", "--list", "--score"], capture_output=True, timeout=5).stdout
    for line in out.decode(errors="ignore").splitlines():
        score, _, path = line.strip().partition(" ")
        note(path.rstrip("/"), score=float(score))
except (OSError, ValueError, subprocess.TimeoutExpired):
    pass

given = set(sys.argv[1:])
newest = sorted(places, key=lambda p: -places[p][0])[:LIMIT]
visited = sorted((p for p in places if places[p][1]), key=lambda p: -places[p][1])[:LIMIT]
home, found = os.path.expanduser("~"), []
for path in dict.fromkeys([*given, *newest, *visited]):
    if path in ("", "/", home) or not os.path.exists(path):
        continue
    time, score, mime = places[path]
    folder = os.path.isdir(path)
    if folder:
        mime = "inode/directory"
    elif mime in ("", "application/octet-stream"):
        mime = Gio.content_type_guess(path, None)[0]
    found.append({"path": path, "folder": folder, "time": time, "score": score, "mime": mime})

# ---- which apps open what ----
installed = {a.get_id() for a in Gio.AppInfo.get_all()}
chosen = GLib.KeyFile()
try:
    chosen.load_from_file(os.path.join(GLib.get_user_config_dir(), "mimeapps.list"), GLib.KeyFileFlags.NONE)
except GLib.Error:
    pass


def usual(mime):
    # The default may be stored under a name the app no longer has
    # (nautilus.desktop, now org.gnome.Nautilus.desktop); then follow it.
    try:
        for want in chosen.get_string("Default Applications", mime).split(";"):
            if want in installed:
                return want
            for have in sorted(installed) if want else []:
                if have.lower().endswith("." + want.lower()):
                    return have
    except GLib.Error:
        pass
    app = Gio.AppInfo.get_default_for_type(mime, False)
    return app.get_id() if app else ""


kinds = {}
for mime in sorted({p["mime"] for p in found}):
    kinds[mime] = {
        "usual": usual(mime),
        # Also those hidden from menus: Okular has a hidden entry for each type.
        # Not kitty's; it only passes files on.
        "apps": [a.get_id() for a in Gio.AppInfo.get_all_for_type(mime) if a.get_id() != "kitty-open.desktop"],
    }
print(json.dumps({"places": found, "kinds": kinds, "browser": usual("x-scheme-handler/https")}))
