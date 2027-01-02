#!/bin/bash
# setup.sh: build LineageOS 22.2 (Android 15) for the RED Hydrogen One, one step at a time.
# It works on the computer only and never touches a phone. The guide is docs/START-TO-FINISH.md.
#
#   setup.sh            show what is done and what comes next
#   setup.sh next       run the next step
#   setup.sh STEP       run one step again:
#                       check packages source patch kernel files keys build sign
#   setup.sh reset      undo all changes in the downloaded source, for an update or a fresh start
#
# Everything goes into ~/hydrogenone. For another place, set H1_WORK, each time:
#   H1_WORK=/big/disk/hydrogenone ./setup.sh
# Other settings: H1_JOBS (parallel jobs), H1_VARIANT (user, or userdebug to look for problems)
set -euo pipefail

steps=(check packages source patch kernel files keys build sign)
here=$(cd "$(dirname "$0")" && pwd)
work=${H1_WORK:-$HOME/hydrogenone}
case $work in /*) ;; *) echo "H1_WORK must be a full path that starts with /"; exit 1 ;; esac
case $work$here in *[[:space:]]*) echo "The folders may not have spaces in their names: $work, $here"; exit 1 ;; esac
src=$work/android15; red=$work/red-android9; extra=$work/extra-apps; stock=$work/stock
tools=$work/tools; out=$work/images; done_dir=$work/.done; logs=$work/logs
certs=$HOME/.android-certs/hydrogenone
variant=${H1_VARIANT:-user}
case $variant in user|userdebug) ;; *) echo "H1_VARIANT must be user or userdebug"; exit 1 ;; esac

kernel_commit=6b8b478e9aacc68f020d3869dfaf4168c7306876
apktool_url=https://github.com/iBotPeaches/Apktool/releases/download/v3.0.1/apktool_3.0.1.jar
apktool_sha=b947b945b4bc455609ba768d071b64d9e63834079898dbaae15b67bf03bcd362
# Android 11's public key for the boot image; not a secret
verity_url=https://raw.githubusercontent.com/LineageOS/android_build/lineage-18.1/target/product/security
verity_sha='75b2553350ae99867440c036edfb6262d34f878a733bc1a82990c01ef3e44145  verity.pk8
ea9e433bb502a3ddef2c85460b499ab1bf8b2ff3f776b468199e5aa358932d9c  verity.x509.pem'
clang_url=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-11.0.0_r46/clang-r383902b1.tar.gz

say() { printf '\n== %s\n' "$*"; }
stop() { printf '\nSTOPPED: %s\n' "$1" >&2; shift; for l in "$@"; do printf '  %s\n' "$l" >&2; done; exit 1; }
ask() { local a; read -r -p "$1 [y/N] " a < /dev/tty && [[ $a = [yY]* ]]; }

describe() {
  case $1 in
    check)    echo "is this computer good enough?" ;;
    packages) echo "install the programs that the build needs" ;;
    source)   echo "download Android 15 (very large: hours)" ;;
    patch)    echo "add the Hydrogen One changes" ;;
    kernel)   echo "build the kernel" ;;
    files)    echo "take RED's files from the Android 9 package" ;;
    keys)     echo "make your own signing keys" ;;
    build)    echo "build Android (hours)" ;;
    sign)     echo "sign the boot image and collect the three images" ;;
  esac
}

memory_gb() { awk '/MemTotal/ {printf "%d", ($2 + 524288) / 1048576}' /proc/meminfo; }

step_check() {
  local bad=0 mem free dir=$work
  [ "$(uname -s)-$(uname -m)" = Linux-x86_64 ] || { echo "NO   this needs 64-bit Linux on an Intel or AMD computer"; bad=1; }
  [ "$(id -u)" != 0 ] || { echo "NO   do not run this as root"; bad=1; }
  mem=$(memory_gb)
  if [ "$mem" -ge 30 ]; then echo "ok   memory: $mem GB"
  else echo "NO   memory: $mem GB. The build needs 32 GB; with less it is likely to be killed"; bad=1; fi
  while [ ! -d "$dir" ]; do dir=$(dirname "$dir"); done
  free=$(df -BG --output=avail "$dir" | tail -1 | tr -dc 0-9)
  if [ -d "$src/.repo" ] || [ "$free" -ge 400 ]; then echo "ok   free space for $work: $free GB"
  else echo "NO   free space for $work: $free GB, 400 GB needed. Set H1_WORK to a folder on a bigger disk"; bad=1; fi
  case $(stat -f -c %T "$dir") in
    ext2/ext3|btrfs|xfs|f2fs|zfs) echo "ok   file system" ;;
    *) echo "??   file system $(stat -f -c %T "$dir"): we have only used ext4 and btrfs. NTFS and exFAT do not work" ;;
  esac
  if command -v apt-get > /dev/null || command -v dnf > /dev/null; then echo "ok   packages can be installed with apt or dnf"
  else echo "??   no apt or dnf here: you must install the packages yourself"; fi
  [ $bad = 0 ] || stop "this computer does not meet the needs above." \
    "To try anyway, skip this check: $0 packages"
}

step_packages() {
  local cmd
  if command -v dnf > /dev/null; then
    cmd=(sudo dnf install bc bison bzip2 cpio curl diffutils e2fsprogs file flex gcc gcc-c++ git git-lfs gnupg2 gperf
      ImageMagick android-tools elfutils-libelf-devel libxcrypt-compat libxml2 libxslt lz4 lzop make
      ncurses-compat-libs openssl openssl-devel openssl-devel-engine patch perl-interpreter python3 python3-protobuf
      rsync squashfs-tools unzip usbutils xz zip zlib-ng-compat-devel)
  elif command -v apt-get > /dev/null; then
    cmd=(sudo apt-get install bc bison build-essential bzip2 cpio curl e2fsprogs file flex g++-multilib gcc-multilib git
      git-lfs gnupg gperf imagemagick adb fastboot android-sdk-platform-tools-common android-sdk-libsparse-utils libelf-dev libncurses-dev libssl-dev
      libxml2-utils lz4 lzop openssl patch perl protobuf-compiler python3 python3-protobuf python3-venv rsync
      squashfs-tools unzip usbutils xsltproc xz-utils zip zlib1g-dev)
  else
    stop "only Fedora (dnf) and Ubuntu or Debian (apt) are known here." \
      "Install the packages that are listed in step_packages of $0 under your system's names." \
      "Then: mkdir -p $done_dir && touch $done_dir/packages"
  fi
  echo "This will run, and ask for your password:"; echo "  ${cmd[*]}"
  ask "Go on?" || stop "nothing was installed."
  if [ "${cmd[1]}" = apt-get ]; then sudo apt-get update; fi
  "${cmd[@]}"
  mkdir -p "$tools"
  if ! command -v repo > /dev/null && [ ! -x "$tools/repo" ]; then
    curl -fL https://storage.googleapis.com/git-repo-downloads/repo -o "$tools/repo.part"
    chmod +x "$tools/repo.part"; mv "$tools/repo.part" "$tools/repo"
  fi
  need git git-lfs curl openssl simg2img debugfs python3 zip unzip bc bison flex
  magick_command > /dev/null
}

need() {
  local c missing=()
  for c in "$@"; do command -v "$c" > /dev/null || [ -x "/usr/sbin/$c" ] || missing+=("$c"); done
  [ ${#missing[@]} = 0 ] || stop "these programs are missing: ${missing[*]}" "Run: $0 packages"
}

magick_command() {
  if command -v magick > /dev/null; then echo magick
  elif command -v convert > /dev/null; then echo convert
  else stop "ImageMagick is missing." "Run: $0 packages"; fi
}

step_source() {
  need git git-lfs curl python3
  # repo wants a name; it stays on this computer. Only set here, not in your own git settings.
  if ! git config --get user.email > /dev/null; then
    export GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=user.name GIT_CONFIG_VALUE_0=builder \
      GIT_CONFIG_KEY_1=user.email GIT_CONFIG_VALUE_1=builder@example.invalid
  fi
  mkdir -p "$src"; cd "$src"
  # manifest.xml names the exact versions that we used; newer ones may not fit our patches
  if [ ! -d .repo/manifests ]; then
    repo init -u https://github.com/LineageOS/android.git -b lineage-22.2 --git-lfs --no-clone-bundle < /dev/null
  fi
  cp "$here/manifest.xml" .repo/manifests/hydrogenone.xml
  repo init -m hydrogenone.xml < /dev/null
  local try
  for try in 1 2 3; do
    repo sync -c -j4 --no-tags --no-clone-bundle && break
    [ $try != 3 ] || stop "the download failed three times." \
      "What is there is kept. Run the same command again, perhaps later: servers limit big downloads."
    echo "The download was interrupted. Trying again in a minute."; sleep 60
  done
  if [ ! -x "$tools/clang-r383902b1/bin/clang" ]; then
    mkdir -p "$tools/clang.part"
    curl -fL --retry 3 "$clang_url" | tar -xz -C "$tools/clang.part"
    mv "$tools/clang.part" "$tools/clang-r383902b1"
  fi
}

step_patch() {
  [ -f "$src/build/envsetup.sh" ] || stop "the Android source is not complete." "Run: $0 source"
  if [ -d "$src/device/red/hydrogenone" ]; then
    echo "device/red/hydrogenone is already there; the patches are not applied again"
  else
    H1_SETUP=1 "$here/apply.sh" "$src" || stop "the changes do not fit, or only some were applied." \
      "Did this stop halfway before? Then run: $0 reset"
  fi
  # Limits the memory of the planning step. It is not in the series, because others can do without.
  if [ -f "$here/patches/build_blueprint.patch" ] && git -C "$src/build/blueprint" apply --check "$here/patches/build_blueprint.patch" 2> /dev/null; then
    git -C "$src/build/blueprint" apply --whitespace=nowarn "$here/patches/build_blueprint.patch"
  fi
  local k=$src/kernel/red/msm8998
  if [ ! -f "$k/arch/arm64/configs/lineageos_hydrogenone_defconfig" ]; then
    [ "$(git -C "$k" rev-parse HEAD)" = "$kernel_commit" ] || git -C "$k" checkout -q --detach "$kernel_commit"
    git -C "$k" apply --whitespace=nowarn "$here/kernel-source/hydrogenone-4.4.302.patch"
    echo "patched the kernel"
  fi
}

step_kernel() {
  local k=$src/kernel/red/msm8998 gcc=$src/prebuilts/gcc/linux-x86
  [ -f "$k/arch/arm64/configs/lineageos_hydrogenone_defconfig" ] || stop "the kernel is not patched." "Run: $0 patch"
  cd "$k"
  export PATH="$tools/clang-r383902b1/bin:$gcc/aarch64/aarch64-linux-android-4.9/bin:$gcc/arm/arm-linux-androideabi-4.9/bin:$PATH"
  # Without these, your user name and computer name end up in the kernel
  export KBUILD_BUILD_USER=hydrogenone KBUILD_BUILD_HOST=lineage
  local m=(make O=out ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-android-
    CROSS_COMPILE_ARM32=arm-linux-androideabi- KCFLAGS=-Wno-error)
  clang --version > /dev/null || stop "the kernel compiler does not start." "Delete $tools/clang-r383902b1 and run: $0 source"
  "${m[@]}" lineageos_hydrogenone_defconfig
  "${m[@]}" HOSTCFLAGS="-Wall -O2 -fomit-frame-pointer -std=gnu89 -fcommon -Wno-error" -j"$(nproc)" Image.gz
  [ -s out/arch/arm64/boot/Image.gz ] || stop "no kernel came out."
}

step_files() {
  need simg2img debugfs python3 unzip zip curl
  [ -s "$src/kernel/red/msm8998/out/arch/arm64/boot/Image.gz" ] || stop "the kernel must be built first." "Run: $0 kernel"
  mkdir -p "$red" "$extra" "$stock"
  local f package java=$src/prebuilts/jdk/jdk21/linux-x86/bin/java magick dev=$src/device/red/hydrogenone
  magick=$(magick_command)
  package=$(find "$red" -name vendor.img -printf '%h\n' | head -1)
  [ -n "$package" ] || stop "RED's Android 9 package is not there yet." \
    "Unpack H1A1000.082ho.01.00.10r.118_userdebug_fastboot into $red" \
    "See docs/START-TO-FINISH.md, step 3."
  say "Checking RED's package"
  for f in system.img vendor.img boot.img; do
    [ -f "$package/$f" ] || stop "$f is missing in $package"
    (cd "$package" && grep " $f\$" "$here/../docs/android9-118.sha256" | sha256sum -c -) ||
      stop "$f is not the file that we know." "Is it build .118? Download or unpack it again."
  done
  for f in system vendor; do
    [ -f "$stock/$f.img" ] || { simg2img "$package/$f.img" "$stock/$f.part"; mv "$stock/$f.part" "$stock/$f.img"; }
  done
  cp "$package/boot.img" "$stock/"

  mkdir -p "$tools/bin"
  if [ ! -f "$tools/apktool.jar" ]; then
    curl -fL "$apktool_url" -o "$tools/apktool.part"
    echo "$apktool_sha  $tools/apktool.part" | sha256sum -c - || stop "apktool is not the file that we know."
    mv "$tools/apktool.part" "$tools/apktool.jar"
  fi
  printf '#!/bin/sh\nexec "%s" -jar "%s" "$@"\n' "$java" "$tools/apktool.jar" > "$tools/bin/apktool"
  chmod +x "$tools/bin/apktool"; export PATH="$tools/bin:$PATH"

  say "RED's files"
  python3 "$here/tools/prepare-stock.py" "$stock" "$src" "$extra" | tee "$logs/prepare-stock.txt"
  if grep -qE 'Still missing|could not make' "$logs/prepare-stock.txt"; then stop "some files are missing; see the list above."; fi

  say "Carbon texture"   # a part of RED's wallpaper, which prepare-stock.py has just put there
  local d pic=hydrogen_carbon.jpg carbon=$stock/carbon.jpg
  "$magick" "$dev/branding/overlay/frameworks/base/core/res/res/drawable-560dpi/default_wallpaper.jpg" \
    -resize x3850 -crop 1440x3850+0+0 +repage -roll +0-2415 -crop 1440x2560+0+0 +repage -quality 92 "$carbon"
  "$magick" "$carbon" -crop 1440x900+0+0 +repage -quality 90 "$stock/keyboard.jpg"
  for d in frameworks/base/packages/SystemUI packages/apps/Settings packages/apps/LineageParts; do
    mkdir -p "$src/$d/res/drawable-nodpi"; cp "$carbon" "$src/$d/res/drawable-nodpi/$pic"
  done
  d=$src/packages/inputmethods/LatinIME/java/res/drawable-nodpi
  mkdir -p "$d"; cp "$stock/keyboard.jpg" "$d/hydrogen_keyboard_carbon.jpg"

  say "Vendor files"
  (cd "$dev" && ./extract-files.py "$stock/unpacked")
  say "Calling app"
  "$here/tools/make-ims.sh" "$src" "$stock"
}

step_keys() {
  local k keys=$src/vendor/lineage-priv/keys names=(releasekey platform shared media networkstack sdk_sandbox bluetooth nfc testkey)
  need openssl
  umask 077; mkdir -p "$certs" "$keys"
  for k in "${names[@]}"; do
    if [ -s "$certs/$k.pk8" ] && [ -s "$certs/$k.x509.pem" ]; then echo "kept $k"; continue; fi
    # make_key ends with an error code even when it worked
    (cd "$src" && echo | development/tools/make_key "$certs/$k" '/CN=My Hydrogen One build/' > /dev/null 2>&1) || true
    [ -s "$certs/$k.pk8" ] && [ -s "$certs/$k.x509.pem" ] || stop "could not make the key $k"
    echo "made $k"
  done
  for k in "${names[@]}"; do cp "$certs/$k.pk8" "$certs/$k.x509.pem" "$keys/"; done
  echo 'PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey' > "$keys/keys.mk"
  cat <<END

Your keys are in $certs
COPY THAT FOLDER TO A USB STICK NOW. Without these keys you cannot update the phone later
without erasing it. Never give them to anyone and never put them online.
END
}

step_build() {
  [ -f "$src/vendor/lineage-priv/keys/keys.mk" ] || stop "make your keys first." "Run: $0 keys"
  [ -s "$src/device/red/hydrogenone/prebuilt/ims/ims-hydrogenone.apk" ] || stop "RED's files are not complete." "Run: $0 files"
  local jobs=${H1_JOBS:-4}
  # Without these, your user name and computer name end up in the system
  export BUILD_USERNAME=${BUILD_USERNAME:-hydrogenone} BUILD_HOSTNAME=${BUILD_HOSTNAME:-lineage}
  # With 32 GB the planning step only fits with these limits
  if [ "$(memory_gb)" -lt 60 ]; then
    export GOGC=${GOGC:-40} GOMEMLIMIT=${GOMEMLIMIT:-15GiB} NINJA_HIGHMEM_NUM_JOBS=${NINJA_HIGHMEM_NUM_JOBS:-1}
  fi
  echo "Building with $jobs jobs. The full log is $logs/build-android.txt"
  (
    set +eu
    cd "$src" && unset OUT_DIR && source build/envsetup.sh > /dev/null &&
      lunch "lineage_hydrogenone-bp1a-$variant" && m -j"$jobs" bootimage vendorimage systemimage
  ) 2>&1 | tee "$logs/build-android.txt" || {
    grep -nE 'error:|FAILED:|ninja: error|Killed|missing depend' "$logs/build-android.txt" | head -20 || true
    stop "the build failed; the first lines with 'error' above matter most." \
      "'Killed' means too little memory: close other programs and use fewer jobs: H1_JOBS=2 $0 build" \
      "Running this step again goes on where it stopped."
  }
}

step_sign() {
  local p=$src/out/target/product/hydrogenone f verity=$tools/android11-verity-keys
  for f in boot vendor system; do [ -s "$p/$f.img" ] || stop "$f.img is missing." "Run: $0 build"; done
  say "Is the system signed with your keys?"
  local mine built
  mine=$(openssl x509 -in "$certs/platform.x509.pem" -noout -fingerprint -sha256)
  built=$(unzip -p "$p/system/framework/framework-res.apk" 'META-INF/*.RSA' 2> /dev/null |
    openssl pkcs7 -inform DER -print_certs 2> /dev/null | openssl x509 -noout -fingerprint -sha256 2> /dev/null || true)
  if [ -z "$built" ]; then echo "could not read it from the build; see docs/SIGNING-KEYS.md to check by hand"
  elif [ "$mine" = "$built" ]; then echo "yes"
  else stop "no, the build uses other keys." "Run: $0 keys   and then: $0 build"; fi
  mkdir -p "$out" "$verity"
  for f in verity.pk8 verity.x509.pem; do
    [ -s "$verity/$f" ] || curl -fsSL --retry 3 "$verity_url/$f" -o "$verity/$f" || stop "could not download $f."
  done
  (cd "$verity" && sha256sum --quiet -c - <<< "$verity_sha") ||
    stop "the key for the boot image is not the one that we know." "Delete $verity and run: $0 sign"
  python3 "$here/tools/sign-boot.py" "$p/boot.img" "$verity" "$out/boot-signed.img"
  cp "$p/vendor.img" "$p/system.img" "$out/"
  (cd "$out" && sha256sum boot-signed.img vendor.img system.img > SHA256SUMS)
  echo; ls -lh "$out"
  echo; echo "The three images are in $out. Next: installing, step 5 of docs/START-TO-FINISH.md"
}

run() {
  local s=$1 i
  say "$s: $(describe "$s")"
  if [ "$s" != check ]; then
    mkdir -p "$work" "$done_dir" "$logs"
    export PATH="$PATH:$tools:/usr/sbin"
  fi
  # Called plainly, so that an error inside a step stops the script
  "step_$s"
  mkdir -p "$done_dir"; touch "$done_dir/$s"
  # Later steps build on this one, so they have to run again
  local after=0
  for i in "${steps[@]}"; do
    if [ $after = 1 ] && [ "$s" != check ] && [ "$s" != packages ]; then rm -f "$done_dir/$i"; fi
    if [ "$i" = "$s" ]; then after=1; fi
  done
  say "$s is done."
  status
}

reset_source() {
  [ -d "$src/.repo" ] || stop "there is no downloaded source in $src"
  export PATH="$PATH:$tools"
  echo "This throws away every change in $src, also your own, and takes our changes out again."
  echo "The download, your keys and RED's package stay."
  ask "Go on?" || stop "nothing was changed."
  (cd "$src" && repo forall -c 'git reset --hard -q; git clean -fdq')
  rm -rf "$src/device/red/hydrogenone"
  local s; for s in source patch kernel files keys build sign; do rm -f "$done_dir/$s"; done
  say "The source is clean again."
  status
}

next_step() { local s; for s in "${steps[@]}"; do [ -e "$done_dir/$s" ] || { echo "$s"; return; }; done; }

status() {
  local s n; n=$(next_step)
  echo; echo "Folder: $work"
  for s in "${steps[@]}"; do
    if [ -e "$done_dir/$s" ]; then printf '  [x] '; elif [ "$s" = "$n" ]; then printf '  --> '; else printf '  [ ] '; fi
    printf '%-9s %s\n' "$s" "$(describe "$s")"
  done
  if [ -n "$n" ]; then echo; echo "Next: $0 next"; else echo; echo "All done. The images are in $out"; fi
}

case ${1:-status} in
  status) status ;;
  next) n=$(next_step); if [ -n "$n" ]; then run "$n"; else status; fi ;;
  reset) reset_source ;;
  -h|--help|help) sed -n '2,14s/^# \{0,1\}//p' "$0" ;;
  *) for s in "${steps[@]}"; do if [ "$s" = "$1" ]; then run "$s"; exit 0; fi; done
     echo "unknown step: $1"; sed -n '2,14s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
