# Making your own signing keys

Every Android system is signed. The keys show the phone that an app or update comes from the same
builder. Without your own, the build uses Android's **public** test keys: anyone can then make
an app that your phone treats as part of the system. Make your own before the first build that you
want to use daily.

**Nobody else needs your keys, and you do not need ours.** Everyone who builds makes a set.

## Make them

Once, in the top folder of the Android 15 source:

    umask 077
    mkdir -p ~/.android-certs/hydrogenone vendor/lineage-priv/keys
    for k in releasekey platform shared media networkstack sdk_sandbox bluetooth nfc testkey; do
      echo | development/tools/make_key ~/.android-certs/hydrogenone/$k '/CN=My Hydrogen One build/'
    done
    cp ~/.android-certs/hydrogenone/* vendor/lineage-priv/keys/
    echo 'PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey' \
      > vendor/lineage-priv/keys/keys.mk

- `make_key` ends with an error code even when it worked. There must be 18 files:
  `ls ~/.android-certs/hydrogenone | wc -l`
- The text after `CN=` ends up in every app that you build, where anyone can read it. **Do not use
  your name or e-mail address.**
- `echo |` leaves the password empty. The build cannot use keys with a password.
- `testkey` is your own key under that name, for the parts of our device tree that ask for `testkey`.
- LineageOS reads `vendor/lineage-priv/keys/keys.mk` by itself; nothing else has to be changed.

## Keep them safe

- Copy `~/.android-certs/hydrogenone` to a USB stick that you keep somewhere safe.
- **Lose them and you cannot update your phone without erasing it.**
- **Never publish them**, or put them in a git repository or a cloud folder that others can see.
  Someone who has them can make system apps for your phone.

## Check a build

After building, these two lines must be the same:

    openssl x509 -in vendor/lineage-priv/keys/platform.x509.pem -noout -fingerprint -sha256
    unzip -p out/target/product/hydrogenone/system/framework/framework-res.apk META-INF/*.RSA |
      openssl pkcs7 -inform DER -print_certs | openssl x509 -noout -fingerprint -sha256

If the second command finds nothing, use `apksigner verify --print-certs` on that file.

## Changing keys later

A phone with a system signed by other keys (test keys, or another builder's) must be erased before
yours will run on it properly. This is also why you cannot switch between two people's builds.

## The boot image is different

RED's bootloader accepts a boot image signed with Android's **public** `verity` key. Your own key
does not work there. [BUILDING.md](BUILDING.md) has the command.
