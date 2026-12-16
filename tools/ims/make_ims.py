#!/usr/bin/env python3
"""Adapt RED's stock Android 9 ims.apk for Android 11 (voice only). Output is unsigned.
usage: make_ims.py stock.apk ims-ext-common.jar hidl-manager.jar out.apk"""
import sys,zipfile,hashlib,zlib,struct
src,ext,hidl,out=sys.argv[1:]
zi=zipfile.ZipFile(src); d=bytearray(zi.read('classes.dex'))
assert hashlib.sha256(zi.read('classes.dex')).hexdigest()==open(__file__.replace('make_ims.py','stock-dex.sha256')).read().strip()
N6='000000000000'
for off,old,new,why in [
 (0x022cfe,'7110c5030000',N6,'ImsMedia: do not load the Android 9 video call library'),
 (0x021fd8,'7110c5030000',N6,'ImsCamera: same'),
 (0x022c22,'7100cd0200000a00','12f0000000000000','ImsMedia.init: report failure (-1) instead of calling it'),
 (0x022e1a,'7100c1020000',N6,'ImsMedia.deInit: nothing to shut down'),
 (0x02a258,'6e2054014000',N6,'callSessionPropertyChanged(int) does not exist on Android 11'),
 (0x04419e,'71201b011000',N6,'do not publish qti.ims.ext; nothing uses it here'),
 (0x024954,'2201ce001a02f60570209d0321002701','28fe'+'0000'*7,'ImsVideoGlobals.init: a second start is normal on Android 11, keep the first instance'),
 (0x043060,'7100280300000c006e202f0310000e00','0e00'+'0000'*6+'0e00','ImsServiceSub.onNewCall: do not tell the unused video code about new calls'),
]:
    o=bytes.fromhex(old); assert d[off:off+len(o)]==o,(why,d[off:off+len(o)].hex()); d[off:off+len(o)]=bytes.fromhex(new); print('patched',hex(off),why)
d[12:32]=hashlib.sha1(d[32:]).digest(); d[8:12]=struct.pack('<I',zlib.adler32(bytes(d[12:]))&0xffffffff)
with zipfile.ZipFile(out,'w') as z:
    for i in zi.infolist():
        if i.filename.startswith('META-INF/') or i.filename=='classes.dex': continue
        z.writestr(i.filename,zi.read(i.filename),compress_type=i.compress_type)
    z.writestr('classes.dex',bytes(d),compress_type=8)
    for n,j in (('classes2.dex',ext),('classes3.dex',hidl)): z.writestr(n,zipfile.ZipFile(j).read('classes.dex'),compress_type=8)
