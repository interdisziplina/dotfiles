#!/usr/bin/python3 -I
# For Clips.qml: after an entry was deleted, wipe what is left of it from the database.
# Deleting only marks its pages (blocks of the file) as free; the text would stay readable
# in there until they are used again. Fills the free pages of the bbolt file $1 with zeros.
# Nothing else is touched, and when anything looks unfamiliar, nothing at all.
import fcntl, os, struct, sys

HEAD = struct.Struct("<QHHI")                   # page: id, flags, count, overflow
META = struct.Struct("<IIIIQQQQQ")              # magic, version, page size, flags, root, sequence, freelist, end, transaction
MAGIC, IS_FREELIST = 0xED0CDAED, 0x10

with open(sys.argv[1], "r+b") as f:
    fcntl.flock(f, fcntl.LOCK_EX)               # the same lock that cliphist takes
    data = f.read()

    def meta(at):
        if len(data) < at + HEAD.size + META.size + 8:
            return None
        m = META.unpack_from(data, at + HEAD.size)
        body = data[at + HEAD.size:at + HEAD.size + META.size]
        total = 0xCBF29CE484222325              # its checksum: FNV-1a
        for b in body:
            total = (total ^ b) * 0x100000001B3 % 2**64
        good = m[0] == MAGIC and m[1] == 2 and struct.unpack_from("<Q", data, at + HEAD.size + META.size)[0] == total
        return m if good else None

    size = os.sysconf("SC_PAGE_SIZE")
    metas = [m for m in (meta(0), meta(size)) if m and m[2] == size]
    if not metas:
        sys.exit("not a database I know")
    now = max(metas, key=lambda m: m[8])        # the later of the two is the valid one
    at, end = now[6] * size, now[7]
    if now[6] >= end:
        sys.exit("no list of free pages")
    page, flags, count, _ = HEAD.unpack_from(data, at)
    if page != now[6] or flags != IS_FREELIST:
        sys.exit("no list of free pages")
    at += HEAD.size
    if count == 0xFFFF:                         # too many for that field: the first number says how many
        count, at = struct.unpack_from("<Q", data, at)[0], at + 8
    free = struct.unpack_from(f"<{count}Q", data, at)
    if any(not 2 <= p < end for p in free):
        sys.exit("a list of free pages I do not understand")
    for p in free:
        f.seek(p * size)
        f.write(bytes(size))
    if len(data) > end * size:                  # never used, or no longer
        f.seek(end * size)
        f.write(bytes(len(data) - end * size))
