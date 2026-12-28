#!/usr/bin/env python3
"""patch.py app.apk classes.dex: write the app's main dex, patched for Android 15"""
import sys,zipfile,hashlib,zlib,struct
d=bytearray(zipfile.ZipFile(sys.argv[1]).read('classes.dex'))
# WifiCallingQuickSettingsReceiver.getPendingIntent: flags 0 -> FLAG_IMMUTABLE, required since Android 12
o=0x0496f0; assert d[o:o+6]==bytes.fromhex('000012111202'); d[o:o+6]=bytes.fromhex('121115020004')
d[12:32]=hashlib.sha1(d[32:]).digest(); d[8:12]=struct.pack('<I',zlib.adler32(bytes(d[12:]))&0xffffffff)
open(sys.argv[2],'wb').write(d)
