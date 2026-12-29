"""Reject uncompressed or incomplete universal APKs before publishing."""
import sys
import zipfile
from pathlib import Path

apk = Path(sys.argv[1])
with zipfile.ZipFile(apk) as archive:
    for abi, elf_class, machine in [("armeabi-v7a", 1, 40), ("arm64-v8a", 2, 183)]:
        entry = archive.getinfo(f"lib/{abi}/libgodot_android.so")
        with archive.open(entry) as library:
            header = library.read(20)
        if header[:5] != b"\x7fELF" + bytes([elf_class]) or int.from_bytes(header[18:20], "little") != machine:
            raise SystemExit(f"Wrong native library for {abi}")
        if entry.compress_type != zipfile.ZIP_DEFLATED:
            raise SystemExit(f"Godot library for {abi} is not compressed")
        print(f"{abi}: {entry.file_size:,} -> {entry.compress_size:,} bytes")
print(f"Universal APK: {apk.stat().st_size:,} bytes")
if apk.stat().st_size >= 149_803_023:
    raise SystemExit("APK not smaller than 0.4.0")
