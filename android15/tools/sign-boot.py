#!/usr/bin/env python3
"""sign-boot.py boot.img KEYS_DIR signed.img: sign a boot image as /boot for RED's bootloader.

KEYS_DIR holds AOSP's public verity.pk8 and verity.x509.pem (build/target/product/security in an
Android 11 source tree). Same result as Android 11's boot_signer; needs openssl.
"""
import struct, subprocess, sys

src, keys, dst = sys.argv[1:]


def der(tag, body):
    n = len(body)
    size = bytes([n]) if n < 128 else bytes([0x80 | (n.bit_length() + 7) // 8]) + n.to_bytes((n.bit_length() + 7) // 8, 'big')
    return bytes([tag]) + size + body


image = open(src, 'rb').read()
if image[:8] != b'ANDROID!':
    sys.exit('not a boot image')
kernel, _, ramdisk, _, second, _, _, page, version = struct.unpack('<9I', image[8:44])
if version != 0:
    sys.exit('only boot image header version 0 is supported')
size = page + sum((n + page - 1) // page * page for n in (kernel, ramdisk, second))
if len(image) < size:
    sys.exit('boot image is cut short')
image = image[:size]

length = size.to_bytes(size.bit_length() // 8 + 1, 'big')
attributes = der(0x30, der(0x13, b'/boot') + der(0x02, length))
signature = subprocess.run(['openssl', 'dgst', '-sha256', '-sign', f'{keys}/verity.pk8', '-keyform', 'DER'],
                           input=image + attributes, stdout=subprocess.PIPE, check=True).stdout
certificate = subprocess.run(['openssl', 'x509', '-in', f'{keys}/verity.x509.pem', '-outform', 'DER'],
                             stdout=subprocess.PIPE, check=True).stdout
sha256_rsa = der(0x30, bytes.fromhex('06092a864886f70d01010b'))
block = der(0x30, der(0x02, b'\1') + certificate + sha256_rsa + attributes + der(0x04, signature))
open(dst, 'wb').write(image + block)
print(f'signed {dst}: {size} bytes of image, {len(block)} bytes of signature')
