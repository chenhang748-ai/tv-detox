#!/bin/sh
set -e
sudo apt-get update -qq
sudo apt-get install -y -qq clang lld git file
rm -rf sdks
git clone --depth 1 --filter=blob:none --sparse https://github.com/theos/sdks sdks
cd sdks
git sparse-checkout set iPhoneOS16.5.sdk
cd ..
mkdir -p out
clang++ -target arm64-apple-ios15.0 \
  -isysroot sdks/iPhoneOS16.5.sdk \
  -dynamiclib -fobjc-arc -fblocks -O2 -x objective-c++ \
  -fuse-ld=/usr/bin/ld64.lld \
  -Wl,-arch,arm64 -Wl,-platform_version,ios,15.0,16.5 \
  -framework UIKit -framework Foundation -framework QuartzCore \
  -Wl,-install_name,@executable_path/Frameworks/DragonGA.dylib \
  -Wl,-undefined,dynamic_lookup \
  -o out/tvhome.apk \
  v5/Tweak.x v5/esp.mm
file out/tvhome.apk
ls -l out/tvhome.apk
