import hashlib
import pathlib
import struct
import sys
import tempfile
import unittest
import zipfile

sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"scripts"))
from original_inventory import dex_inventory, inventory

def sample():
    names=[b"Landroid/app/Activity;",b"Lcom/swiftsoft/anixartd/Main;"]
    data=bytearray(160)
    data[:8]=b"dex\n035\x00"
    struct.pack_into("<I",data,40,0x12345678)
    struct.pack_into("<II",data,56,2,112)
    struct.pack_into("<II",data,64,2,120)
    struct.pack_into("<II",data,96,1,128)
    struct.pack_into("<II",data,120,0,1)
    struct.pack_into("<I",data,128,1)
    for i,n in enumerate(names):
        struct.pack_into("<I",data,112+i*4,len(data))
        data.extend(bytes([len(n)])+n+b"\0")
    struct.pack_into("<I",data,32,len(data))
    return bytes(data)

class InventoryTest(unittest.TestCase):
    def test_known_groups(self):
        r=dex_inventory(sample())
        self.assertEqual(r["class_definitions"],1)
        self.assertEqual(r["referenced_types_by_group"]["android_platform"],1)
        self.assertEqual(r["defined_classes_by_group"]["app_package"],1)
    def test_invalid_header(self):
        with self.assertRaises(ValueError): dex_inventory(b"not dex")
    def test_bad_type_table(self):
        b=bytearray(sample())
        struct.pack_into("<I",b,68,999999)
        with self.assertRaises(ValueError): dex_inventory(b)
    def test_apk_integrity(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d)/"fixture.apk"
            with zipfile.ZipFile(p,"w") as z:
                z.writestr("classes.dex",sample())
                z.writestr("lib/arm64-v8a/test.so",b"fake")
            with self.assertRaises(ValueError): inventory(p,"wrong")
            r=inventory(p,hashlib.sha256(p.read_bytes()).hexdigest())
            self.assertEqual(r["native_libraries_by_abi"],{"arm64-v8a":1})
