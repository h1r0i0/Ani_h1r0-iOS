"""Read-only APK/Dalvik inventory. Never export code, resource text or secrets."""
import argparse
import collections
import hashlib
import json
import re
import struct
import zipfile
from pathlib import Path

GROUPS = {
    "android_platform": ("Landroid/",),
    "androidx": ("Landroidx/",),
    "material_ui": ("Lcom/google/android/material/",),
    "kotlin": ("Lkotlin/", "Lkotlinx/"),
    "network_retrofit": ("Lretrofit2/",),
    "network_okhttp": ("Lokhttp3/", "Lokio/"),
    "media_exoplayer": ("Landroidx/media3/", "Lcom/google/android/exoplayer2/"),
    "firebase": ("Lcom/google/firebase/",),
    "google_play_services": ("Lcom/google/android/gms/",),
    "room_sqlite": ("Landroidx/room/", "Landroid/database/sqlite/"),
    "image_loading": ("Lcom/bumptech/glide/", "Lcoil/", "Lcoil3/", "Lcom/squareup/picasso/"),
    "reactive": ("Lio/reactivex/", "Lrx/"),
    "dependency_injection": ("Ldagger/", "Ljavax/inject/", "Lorg/koin/"),
    "webview": ("Landroid/webkit/",),
    "notifications": ("Landroid/app/Notification", "Landroidx/core/app/Notification"),
    "background_work": ("Landroidx/work/", "Landroid/app/job/"),
    "java_standard": ("Ljava/", "Ljavax/"),
    "app_package": ("Lcom/swiftsoft/anixart",),
}

def u32(data, offset):
    return struct.unpack_from("<I", data, offset)[0]

def table(data, offset, width):
    count, start = struct.unpack_from("<II", data, offset)
    if count and (start < 112 or start + count * width > len(data)):
        raise ValueError("Invalid DEX table range")
    return count, start

def string_bytes(data, offset):
    if offset >= len(data):
        raise ValueError("Invalid DEX string offset")
    # Skip unsigned LEB128 UTF-16 length, then read MUTF-8 through the terminator.
    for _ in range(5):
        if offset >= len(data):
            raise ValueError("Truncated DEX string length")
        b = data[offset]
        offset += 1
        if b < 128:
            break
    else:
        raise ValueError("Invalid DEX string length")
    end = data.find(b"\0", offset)
    if end == -1:
        raise ValueError("Unterminated DEX string")
    return data[offset:end].decode("utf-8", "replace")

def dex_inventory(data):
    if len(data) < 112 or not re.fullmatch(rb"dex\n[0-9]{3}\x00", data[:8]):
        raise ValueError("Invalid DEX header")
    if u32(data,32) != len(data) or u32(data,40) != 0x12345678:
        raise ValueError("Unsupported DEX size or endian format")
    ns, so = table(data, 56, 4)
    nt, to = table(data, 64, 4)
    nm, _ = table(data, 88, 8)
    nc, co = table(data, 96, 32)
    def descriptor(index):
        if index >= nt:
            raise ValueError("Invalid type index")
        si = u32(data, to + index*4)
        if si >= ns:
            raise ValueError("Invalid string index")
        return string_bytes(data, u32(data, so + si*4)).lstrip("[")
    referenced = [descriptor(i) for i in range(nt)]
    defined = [descriptor(u32(data,co+i*32)) for i in range(nc)]
    counts = lambda entries: {k:sum(x.startswith(v) for x in entries) for k,v in GROUPS.items()}
    return {"class_definitions":nc,"method_id_entries":nm,"type_id_entries":nt,
            "referenced_types_by_group":counts(referenced),
            "defined_classes_by_group":counts(defined)}

def inventory(path, expected):
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if digest != expected:
        raise ValueError("APK hash mismatch")
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        if len(names) != len(set(names)):
            raise ValueError("Duplicate archive entries")
        dex = {}
        for n in names:
            if re.fullmatch(r"classes(?:[0-9]+)?\.dex", n):
                if z.getinfo(n).file_size > 128*1024*1024:
                    raise ValueError("DEX exceeds size limit")
                dex[n] = dex_inventory(z.read(n))
        if not dex:
            raise ValueError("No DEX files")
        abis = collections.Counter(n.split("/")[1] for n in names if re.fullmatch(r"lib/[^/]+/[^/]+\.so",n))
        res = collections.Counter(n.split("/")[1].split("-")[0] for n in names if n.startswith("res/") and n.count("/")>=2 and not n.endswith("/"))
    return {"apk_sha256":digest,"dex_files":dex,"native_libraries_by_abi":dict(abis),
            "resource_file_counts":dict(res),"notes":["Group counts overlap; names may be obfuscated.","Method IDs are references, not original source method counts.","No proprietary code or resource contents included."]}

if __name__ == "__main__":
    p=argparse.ArgumentParser()
    p.add_argument("apk",type=Path)
    p.add_argument("--sha256",required=True)
    p.add_argument("--out",type=Path,required=True)
    a=p.parse_args()
    result=inventory(a.apk,a.sha256)
    a.out.parent.mkdir(parents=True,exist_ok=True)
    a.out.write_text(json.dumps(result,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    print(json.dumps(result,indent=2,ensure_ascii=False))
