#!/usr/bin/env python3
"""prepare-stock.py STOCK ANDROID [EXTRA...]: fill in the files that this repository leaves out.

STOCK    folder with raw copies of system.img, vendor.img and boot.img of RED's Android 9 (not 8.1)
ANDROID  LineageOS 22.2 tree in which apply.sh has already run, with the kernel built in
         kernel/red/msm8998/out (arch/arm64/boot/Image.gz)
EXTRA    folders or APK files with apps that are not in the stock system, such as
         CloudMindsCamera.apk 3.9.10 and MPV3D.apk

Nothing in STOCK is changed. Files are recognised by SHA-256, so the wrong version is reported as
missing instead of being used. Needs debugfs (e2fsprogs), and apktool for RED's launcher. Unpacked
copies go to STOCK/unpacked.
"""
import hashlib, os, shutil, struct, subprocess, sys, zipfile, zlib

if len(sys.argv) < 3:
    sys.exit(__doc__)
stock, android, extra = sys.argv[1], sys.argv[2], sys.argv[3:]
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
device = f'{android}/device/red/hydrogenone'
unpacked = f'{stock}/unpacked'
if not os.path.isdir(device):
    sys.exit('run apply.sh first')


def sha(data):
    return hashlib.sha256(data).hexdigest()


def read(path):
    with open(path, 'rb') as f:
        return f.read()


def write(path, data):
    path = f'{device}/{path}'
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f:
        f.write(data)


# 1. Unpack
for name in ('system', 'vendor'):
    with open(f"{stock}/{name}.img", "rb") as f:
        sparse = f.read(4) == b"\x3a\xff\x26\xed"
    if sparse:
        sys.exit(f'{name}.img is a sparse image; convert it with simg2img first')
    if not os.path.isdir(f'{unpacked}/{name}'):
        os.makedirs(f'{unpacked}/{name}')
        subprocess.run(['debugfs', '-R', f'rdump / {unpacked}/{name}', f'{stock}/{name}.img'],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
system = f'{unpacked}/system'
if os.path.isdir(f'{system}/system'):
    system += '/system'
if not os.path.isdir(f'{unpacked}/vendor/lib64') or not os.path.isdir(f'{system}/framework'):
    sys.exit('unpacking failed')

# 2. Vendor libraries: send() without MSG_NOSIGNAL lets qseecomd be killed by SIGPIPE
OLD, NEW = bytes.fromhex('e4031f2a'), bytes.fromhex('04008852')  # mov w4, wzr -> mov w4, #0x4000
for name, before, offsets in (
    ('libdiag', '2c56ec9074029c6fff0d1d9209d5e286cf95b0e7bf827b2ba66d7eca90667ab6',
     (0x20bcc, 0x20d08, 0x20e00, 0x21104, 0x211e0)),
    ('libtime_genoff', '2a8a5f59662b3d1906a9dd800f405abbf07b115c3fce947c4ff4af7df8e60fab',
     (0xa64, 0xba0, 0xc98, 0xf9c, 0x1078)),
    ('libGPreqcancel_svc', '834029995c4d64f804846def9a1799bcc28fd0157dc8e295ffbbae8c135d878f', (0xfec,)),
):
    path = f'{unpacked}/vendor/lib64/{name}.so'
    data = bytearray(read(path))
    if all(data[o:o + 4] == NEW for o in offsets):
        continue
    if sha(data) != before:
        sys.exit(f'{name}.so is another version than the one we know; not changing it')
    for o in offsets:
        assert data[o:o + 4] == OLD
        data[o:o + 4] = NEW
    os.chmod(path, 0o644)
    with open(path, 'wb') as f:
        f.write(data)
    print('patched', name)

# 3. Files that are used as they are, also from inside APKs
wanted = {}
for line in open(f'{here}/docs/missing-files.sha256'):
    digest, path = line.split()
    wanted.setdefault(digest, []).append(path.removeprefix('device/red/hydrogenone/'))
missing = {p for paths in wanted.values() for p in paths}


def offer(data):
    for path in wanted.get(sha(data), ()):
        write(path, data)
        missing.discard(path)


def scan(path):
    if os.path.islink(path) or not os.path.isfile(path):
        return
    data = read(path)
    offer(data)
    if path.endswith('.apk') and data[:2] == b'PK':
        with zipfile.ZipFile(path) as z:
            for i in z.infolist():
                if i.filename.startswith('lib/arm64') or 'default_wallpaper' in i.filename:
                    offer(z.read(i))


for top in (system, f'{unpacked}/vendor', *extra):
    if os.path.isfile(top):
        scan(top)
    for folder, _, files in os.walk(top):
        for f in files:
            scan(os.path.join(folder, f))

# 4. Files that need a small change
def make(path, build):
    try:
        data = build()
    except (OSError, KeyError, AssertionError, subprocess.CalledProcessError) as e:
        print(f'could not make {path}: {e!r}')
        return
    write(path, data)
    missing.discard(path)
    print('made', path)


def info_getter():
    with zipfile.ZipFile(f'{system}/app/CloudmindsFileManager/CloudmindsFileManager.apk') as z:
        d = bytearray(z.read('lib/arm64-v8a/libInfoGetter.so'))
    assert d[0x1688:0x168c] == bytes.fromhex('6c000054'), 'unknown version'
    d[0x1688:0x168c] = bytes.fromhex('03000014')
    return bytes(d)


def boot_animation():
    out = f'{unpacked}/bootanimation.zip'
    with zipfile.ZipFile(f'{system}/media/bootanimation.zip') as src, zipfile.ZipFile(out, 'w') as dst:
        for i in src.infolist():
            if not i.is_dir():
                dst.writestr(i.filename, src.read(i), zipfile.ZIP_STORED)
        dst.writestr('part0/audio.wav', read(f'{system}/media/bootsound.wav'), zipfile.ZIP_STORED)
    return read(out)


def uleb(d, o):
    value = shift = 0
    while True:
        value |= (d[o] & 0x7f) << shift
        shift += 7
        o += 1
        if d[o - 1] < 0x80:
            return value, o


def leia_library():
    """Make package-private fields and constructors public (see leia/Android.bp)."""
    with zipfile.ZipFile(f'{system}/framework/com.leia.android.lights.jar') as z:
        d = bytearray(z.read('classes.dex'))
    string_ids, = struct.unpack_from('<I', d, 0x3c)
    method_ids, = struct.unpack_from('<I', d, 0x5c)
    class_count, class_defs = struct.unpack_from('<II', d, 0x60)

    def constructor(index):
        name, = struct.unpack_from('<I', d, method_ids + 8 * index + 4)
        o, = struct.unpack_from('<I', d, string_ids + 4 * name)
        return d[o + 1:o + 8] == b'<init>\0'

    def public(o):
        flags, end = uleb(d, o)
        if flags & 7 == 0:
            d[o] |= 1
        return end

    for c in range(class_count):
        o, = struct.unpack_from('<I', d, class_defs + 32 * c + 24)
        if not o:
            continue
        counts = []
        for _ in range(4):
            n, o = uleb(d, o)
            counts.append(n)
        for n in counts[:2]:
            for _ in range(n):
                _, o = uleb(d, o)
                o = public(o)
        index = 0
        for _ in range(counts[2]):
            step, o = uleb(d, o)
            index += step
            o = public(o) if constructor(index) else uleb(d, o)[1]
            _, o = uleb(d, o)
    d[12:32] = hashlib.sha1(d[32:]).digest()
    d[8:12] = struct.pack('<I', zlib.adler32(bytes(d[12:])))
    out = f'{unpacked}/leia.jar'
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        z.writestr('classes.dex', bytes(d))
    return read(out)


def kernel():
    boot = read(f'{stock}/boot.img')
    assert boot[:8] == b'ANDROID!', 'boot.img is not a boot image'
    size, = struct.unpack_from('<I', boot, 8)
    page, = struct.unpack_from('<I', boot, 36)
    old = boot[page:page + size]
    o = 0
    while True:
        o = old.find(b'\xd0\x0d\xfe\xed', o)
        assert o >= 0, 'no device tree for this phone in boot.img'
        n, = struct.unpack_from('>I', old, o + 4)
        dtb = old[o:o + n]
        if len(dtb) > 1000 and b'redphone TM CSP PVT\0' in dtb[:1000]:
            break
        o += 4
    assert dtb.count(b'android,fstab\0') == 1, 'unexpected device tree'
    image = read(f'{android}/kernel/red/msm8998/out/arch/arm64/boot/Image.gz')
    return image + dtb.replace(b'android,fstab\0', b'android,nosta\0')


def launcher():
    work = f'{unpacked}/launcher'
    shutil.rmtree(work, ignore_errors=True)
    subprocess.run(['apktool', 'd', '-q', '-r', '-f', '-o', work,
                    f'{system}/priv-app/CloudmindsLauncher/CloudmindsLauncher.apk'], check=True)
    patcher = f'{os.path.dirname(here)}/tools/patch-cloudminds-launcher.py'
    subprocess.run([sys.executable, patcher, f'{work}/smali'], stdout=subprocess.DEVNULL, check=True)
    path = f'{work}/smali/com/cloudminds/launcher3/Launcher.smali'
    code = open(path).read()
    old = 'sget-object v2, Landroid/os/Build;->CM_BORQS_OPERATOR:Ljava/lang/String;'
    assert code.count(old) == 1, 'unknown version'
    with open(path, 'w') as f:
        f.write(code.replace(old, 'const-string v2, "OPEN_MARKET"'))
    subprocess.run(['apktool', 'b', '-q', '-o', f'{unpacked}/launcher.apk', work], check=True)
    return read(f'{unpacked}/launcher.apk')


make('branding/launcher/CloudmindsLauncher.apk', launcher)
make('filemanager/libInfoGetter.so', info_getter)
make('branding/media/bootanimation.zip', boot_animation)
make('leia/com.leia.android.lights.jar', leia_library)
make('prebuilt/Image.gz-dtb', kernel)

# 5. Pictures for the power menu
pictures = []
with zipfile.ZipFile(f'{system}/framework/framework-res.apk') as z:
    for line in open(f'{here}/docs/missing-artwork.txt'):
        path = line.strip()
        name = os.path.basename(path).replace('hydrogen_', 'ic_')
        target = f'{android}/{path}'
        try:
            data = z.read(f'res/drawable-560dpi-v4/{name}')
        except KeyError:
            if not os.path.exists(target):
                pictures.append(path)
            continue
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, 'wb') as f:
            f.write(data)

print(f'\nVendor files for extract-files.py: {unpacked}')
optional = {
    'RedCameraLab.apk': 'our own camera app, not published; nothing is lost',
    'CloudMindsCamera.apk': "RED's camera 3.9.10; without it there are no 3D photos and video",
    'MPV3D.apk': 'the 3D video player',
}
for path in sorted(missing):
    name = os.path.basename(path)
    if name in optional:
        print(f'Left out: {name} ({optional[name]})')
        missing.discard(path)
    elif path.startswith('redcamera/lib/'):
        missing.discard(path)  # inside CloudMindsCamera.apk
    elif name == 'ims-hydrogenone.apk':
        print('Next: make-ims.sh makes the calling app (ims-hydrogenone.apk)')
        missing.discard(path)
if missing:
    print('Still missing (see docs/PROPRIETARY-FILES.md):')
    for path in sorted(missing):
        print('  ', path)
else:
    print('No file is missing.')
if pictures:
    print('Next: the carbon texture. setup.sh makes it; by hand, see docs/PROPRIETARY-FILES.md, part 5:')
    for path in pictures:
        print('  ', path)
