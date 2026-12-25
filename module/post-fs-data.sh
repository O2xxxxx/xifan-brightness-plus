#!/system/bin/sh
cd "${0%/*}" || exit 1
target=/system_ext/etc/display_brightness_config_common.xml
panel=/my_product/vendor/etc/display_brightness_config_P_3.xml
digest() { sha256sum "$1" | cut -d' ' -f1; }
fail() { echo "$1" > state; exit 1; }
[ "$(getprop ro.product.model)" = PJD110 ] || fail model
[ "$(digest "$panel")" = d54ec973c1861a126e366314e3cd197434ce9a48bc08e9a6d96a62032ceae429 ] || fail panel
[ "$(digest "$target")" = 1b2f26cd6907592ed6d234bd41947e31931a5ad47dec737e60bd137a25375ed9 ] || fail common
# Only change six bright-environment targets. Leave HBM and thermal policy to ColorOS.
sed '/<lux_table id="31">/,/<\/lux_table>/ {
 s/>4000,391</>4000,425</
 s/>7000,500</>7000,550</
 s/>10000,545</>10000,610</
 s/>15000,600</>15000,670</
 s/>20000,650</>20000,720</
 s/>30000,720</>30000,770</
}' "$target" > curve.tmp || fail write
[ "$(digest curve.tmp)" = 1f5cc3408dbd292f25abc9912adf4e91160f3a35bb5bf05f42ac5f58ba1465b1 ] || fail verify
chmod 0644 curve.tmp && chcon u:object_r:system_file:s0 curve.tmp && mv -f curve.tmp curve.xml || fail label
mount --bind "$PWD/curve.xml" "$target" || fail mount
echo ok > state
