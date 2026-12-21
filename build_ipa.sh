#!/bin/bash
# Postaví nepodepsané Monolit.ipa pro SideStore / FlareStore (na Macu s Flutterem a Xcode).
set -e
cd "$(dirname "$0")"
bash scripts/setup_platforms.sh
flutter build ios --release --no-codesign
rm -rf build/ipa_tmp && mkdir -p build/ipa_tmp/Payload
cp -R build/ios/iphoneos/Runner.app build/ipa_tmp/Payload/
xattr -cr build/ipa_tmp/Payload
(cd build/ipa_tmp && ditto -c -k --norsrc --keepParent Payload ../../Monolit.ipa)
rm -rf build/ipa_tmp
echo ""
echo "Hotovo: $(pwd)/Monolit.ipa"
