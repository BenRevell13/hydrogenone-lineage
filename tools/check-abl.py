#!/usr/bin/env python3
"""check-abl.py abl.img...: look for RED's "active code" refusal inside bootloader (ABL) files.

This only reads the files. It cannot tell whether a file will start on your phone.
"""
import lzma, re, struct, sys

if len(sys.argv) < 2:
    sys.exit(__doc__)
for name in sys.argv[1:]:
    data = open(name, 'rb').read()
    if data[:4] != b'\x7fELF' or len(data) > 0x100000:
        print(f'{name}: DO NOT FLASH: not an ELF file, or larger than the 1 MiB partition')
        continue
    code = b''
    for m in re.finditer(b'\x5d\x00\x00', data):
        try:
            code = lzma.LZMADecompressor(format=lzma.FORMAT_ALONE).decompress(data[m.start():])
        except (lzma.LZMAError, EOFError):
            continue
        if len(code) > 100000:
            break
    text = code + code.replace(b'\0', b'')
    if b'flashing unlock' not in text.lower():
        print(f'{name}: cannot read it; no result')
    elif b'active code' in text:
        print(f'{name}: contains the "active code" refusal')
    else:
        print(f'{name}: no "active code" text found')
