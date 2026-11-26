#!/usr/bin/env python3
"""Read-only inspection of the owner's AAB; no compiled application is executed."""
import argparse
import hashlib
import json
import re
import zipfile
from pathlib import Path


def varint(data, offset):
    result = shift = 0
    while offset < len(data) and shift < 70:
        byte = data[offset]
        offset += 1
        result |= (byte & 127) << shift
        if byte < 128:
            return result, offset
        shift += 7
    raise ValueError("Invalid protobuf varint")


def fields(data):
    offset, result = 0, []
    while offset < len(data):
        tag, offset = varint(data, offset)
        number, wire = tag >> 3, tag & 7
        if not number:
            raise ValueError("Invalid protobuf field")
        if wire == 0:
            value, offset = varint(data, offset)
        elif wire == 2:
            length, offset = varint(data, offset)
            value = data[offset:offset + length]
            offset += length
        elif wire in (1, 5):
            length = 8 if wire == 1 else 4
            value = data[offset:offset + length]
            offset += length
        else:
            raise ValueError("Unsupported protobuf wire type")
        if offset > len(data):
            raise ValueError("Truncated protobuf field")
        result.append((number, wire, value))
    return result


def attributes(data, depth=0):
    if depth > 24:
        return []
    try:
        parsed = fields(data)
    except (ValueError, IndexError):
        return []
    text = {}
    for number, wire, value in parsed:
        if wire == 2:
            try:
                text[number] = value.decode("utf-8")
            except UnicodeDecodeError:
                pass
    result = []
    if 2 in text and 3 in text and len(text[2]) < 100:
        result.append({"name": text[2], "value": text[3]})
    for _, wire, value in parsed:
        if wire == 2:
            result.extend(attributes(value, depth + 1))
    return result


def inspect(path):
    with zipfile.ZipFile(path) as bundle:
        names = bundle.namelist()
        attrs = attributes(bundle.read("base/manifest/AndroidManifest.xml"))
        metadata_names = {"package", "versionCode", "versionName",
                          "minSdkVersion", "targetSdkVersion", "compileSdkVersion"}
        metadata = {item["name"]: item["value"] for item in attrs
                    if item["name"] in metadata_names}
        binary = bundle.read("base/lib/arm64-v8a/libapp.so")
        strings = [match.group().decode("ascii")
                   for match in re.finditer(rb"[\x20-\x7e]{4,}", binary)]
        assets = {}
        for name in names:
            if (name.startswith("base/assets/flutter_assets/assets/")
                    or ("/mipmap-" in name and name.endswith("/ic_launcher.png"))):
                data = bundle.read(name)
                assets[name] = {"bytes": len(data),
                                "sha256": hashlib.sha256(data).hexdigest()}
        return {
            "input_file": path.name,
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "file_count": len(names),
            "manifest": metadata,
            "permissions": sorted({item["value"] for item in attrs
                                   if item["value"].startswith("android.permission.")}),
            "framework": "Flutter (Dart AOT native libraries)",
            "architectures": sorted({name.split("/")[2] for name in names
                                     if name.startswith("base/lib/")}),
            "source_file_references": sorted({value for value in strings
                                              if value.startswith("package:one_line/")}),
            "preference_key_strings": sorted({value for value in strings
                                              if value.startswith("ol_")}),
            "iap_product_ids": sorted({value for value in strings
                                      if re.fullmatch(r"ol_pack_\d+", value)},
                                     key=lambda value: int(value.rsplit("_", 1)[1])),
            "remote_config_urls": [value for value in strings
                                   if value.startswith("https://api2.blwsmartware.net/")],
            "font_families_detected": [font for font in ("Outfit", "PlayfairDisplay")
                                       if font in strings],
            "exact_assets": assets,
            "native_debug_symbol_files": [name for name in names
                                          if name.endswith("libapp.so.sym")],
            "limits": [
                "Source file names and symbols are not original Dart source files.",
                "No original signing private key is contained in the AAB.",
                "This inspection does not access the Play Console or user journal data.",
            ],
        }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("aab", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    result = inspect(args.aab)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n")
    print(json.dumps(result["manifest"], ensure_ascii=False))
    print("Report:", args.output)


if __name__ == "__main__":
    main()
