"""Download only the single-threaded Web template from Godot's official release ZIP."""
import io
import os
import struct
import urllib.request
import zipfile
import zlib
from pathlib import Path

VERSION = "4.7.2"
data_home = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
target_dir = data_home / f"godot/export_templates/{VERSION}.stable"
needed = {"web_nothreads_release.zip", "web_nothreads_debug.zip"}
needed = {name for name in needed if not (target_dir / name).exists()}
if not needed:
    raise SystemExit(0)
url = f"https://github.com/godotengine/godot-builds/releases/download/{VERSION}-stable/Godot_v{VERSION}-stable_export_templates.tpz"

def get_range(url, range_value):
    request = urllib.request.Request(url, headers={"Range": range_value})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read(), response.geturl()

print("Preparing official Godot Web export template...", flush=True)
with urllib.request.urlopen(urllib.request.Request(url, method="HEAD"), timeout=30) as response:
    total_size = int(response.headers["Content-Length"])
    direct = response.geturl()
tail, direct = get_range(direct, f"bytes={total_size - 131072}-{total_size - 1}")
eocd = tail.rfind(b"PK\x05\x06")
if eocd < 0:
    raise RuntimeError("Release archive directory not found")
_, _, _, _, count, directory_size, directory_offset, _ = struct.unpack_from("<4s4H2LH", tail, eocd)
directory, _ = get_range(direct, f"bytes={directory_offset}-{directory_offset + directory_size - 1}")
offset = 0
for _ in range(count):
    if directory[offset:offset+4] != b"PK\x01\x02":
        raise RuntimeError("Invalid ZIP directory")
    values = struct.unpack_from("<4s6H3L5H2L", directory, offset)
    method, compressed_size = values[4], values[8]
    name_size, extra_size, comment_size, local_offset = values[10], values[11], values[12], values[16]
    name = directory[offset+46:offset+46+name_size].decode()
    basename = name.rsplit("/", 1)[-1]
    if basename in needed:
        header, _ = get_range(direct, f"bytes={local_offset}-{local_offset+29}")
        name_len, extra_len = struct.unpack_from("<HH", header, 26)
        start = local_offset + 30 + name_len + extra_len
        payload, _ = get_range(direct, f"bytes={start}-{start+compressed_size-1}")
        data = zlib.decompress(payload, -15) if method == 8 else payload
        target_dir.mkdir(parents=True, exist_ok=True)
        (target_dir / basename).write_bytes(data)
        print(f"Installed {basename} ({len(data)//1024//1024} MB)", flush=True)
        needed.remove(basename)
    offset += 46 + name_size + extra_size + comment_size
if needed:
    raise RuntimeError("Single-threaded Web template not found")
(target_dir / "version.txt").write_text(f"{VERSION}.stable\n")
