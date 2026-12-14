#!/usr/bin/env bash
# بناء OpenWrt لجهاز Linksys MR7500 (يشغَّل بمستخدم عادي وليس root)
set -euo pipefail
VERSION="${VERSION:-v25.12.6}"
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/openwrt"

[ -d "$SRC" ] || git clone --depth 1 --branch "$VERSION" https://github.com/openwrt/openwrt.git "$SRC"
cd "$SRC"

# مرايا GitHub الرسمية لمستودعات الحزم (بنفس التثبيت على الإصدار)
sed -E 's#https://git.openwrt.org/(feed|project)/([a-z]+)\.git#https://github.com/openwrt/\2.git#' \
  feeds.conf.default > feeds.conf
./scripts/feeds update -a
./scripts/feeds install -a

cp "$HERE/mr7500.config" .config

# اختياري: ضع AQR114C.cld المستخرج من فيرموير Linksys بجانب هذا السكربت
if [ -f "$HERE/AQR114C.cld" ]; then
  mkdir -p files/lib/firmware/marvell
  cp "$HERE/AQR114C.cld" files/lib/firmware/marvell/
fi

make defconfig

# تأكيد أن كل ما طلبناه بقي مفعّلاً
missing=0
while read -r line; do
  grep -qxF "$line" .config || { echo "لم يتفعّل: $line"; missing=1; }
done < <(grep -E '^CONFIG_.*=y$' "$HERE/mr7500.config")
[ "$missing" -eq 0 ]

[ "${CONFIG_ONLY:-0}" = 1 ] && exit 0

make download -j8
make -j"$(nproc)" || make -j1 V=s
ls -lh bin/targets/qualcommax/ipq60xx/
