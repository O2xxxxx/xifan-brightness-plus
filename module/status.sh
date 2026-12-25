#!/system/bin/sh
cd "${0%/*}" || exit 1
target=/system_ext/etc/display_brightness_config_common.xml
pid=$(pidof system_server)
status=$(cat state 2>/dev/null || echo unknown)
digest=$(sha256sum "/proc/$pid/root$target" 2>/dev/null | cut -d' ' -f1)
case "$digest" in
  1f5cc3408dbd292f25abc9912adf4e91160f3a35bb5bf05f42ac5f58ba1465b1)
    status=missing
    if grep -Fq "/brightnessplus/curve.xml $target " "/proc/$pid/mountinfo"; then status=active; fi ;;
  1b2f26cd6907592ed6d234bd41947e31931a5ad47dec737e60bd137a25375ed9)
    status=stock ;;
  *) [ "$status" != ok ] || status=missing ;;
esac
echo status="$status"
[ ! -e disable ] || echo disabled=1
[ ! -e update ] || echo pending=update
# Read the active configuration, including scheduled night mode.
case "$(cmd activity get-config 2>/dev/null | head -n 1)" in
  *-notnight-*) echo theme=light ;;
  *-night-*) echo theme=dark ;;
esac
echo mode=$(settings get system screen_brightness_mode)
echo floor=$(settings get system minimum_screen_brightness_value)
panel=/sys/class/backlight/panel0-backlight
echo raw=$(cat "$panel/brightness")
echo cap=$(cat "$panel/max_brightness")
dumpsys display | awk -F= '
/^ +mCachedBrightnessInfo\.brightness=/ && !x++ {print "value=" $2}
/^ +mCachedBrightnessInfo\.brightnessMax=/ && !y++ {print "max=" $2}
/^ +mScreenAutoBrightness=/ && !z++ {print "auto=" $2}
/realTimeLux=/ {split($0,a,"realTimeLux="); split(a[2],b," "); print "live=" b[1]}
/^ +mFinalLux *=/ {print "lux=" $2}
/^ +mCachedBrightnessInfo\.hbmMode=/ && !h++ {print "hbm=" $2}
/^ +mScreenState=/ && !s++ {print "screen=" $2}
'

dumpsys sensorservice | awk '
/Fusion Light Sensor Next Gen: last/ {k="front";next}
/Ambient Light Sensor Rear Non-wakeup: last/ {k="rear";next}
k && /wall=/ {split($0,a,") "); split(a[2],b,","); if (b[1] ~ /^[0-9.]+$/) v[k]=b[1];next}
{ k="" }
END{for (k in v) print k "=" v[k]}'

# Read-only check for the six front calibration fields. Never change persist.
cal=/mnt/vendor/persist/sensors/registry/registry/alsps_platform.cct.fac_cal
if [ -r "$cal" ]; then
  tr -d '[:space:]' < "$cal" | awk -F'}' '{
    for(i=1;i<=NF;i++) if ($i ~ /"([RGBCW]_cali|ch6)":/ && $i ~ /"data":"[0-9.]+"/) {
      count++; if ($i ~ /"data":"0([.]0+)?"/) zero++
    }
  } END {if(count==6) print "zero=" zero+0}'
fi
