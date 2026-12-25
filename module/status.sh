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

# PJD110 fusion events carry lux, CCT, then R/G/B/C. Keep the newest event
# per sensor, using boot time for age so clock and timezone changes are harmless.
dumpsys sensorservice | awk '
/Fusion Light Sensor Next Gen: last/ {k="front";next}
/Ambient Light Sensor Rear Non-wakeup: last/ {k="rear";next}
k && /[(]ts=[0-9.]+, wall=[0-9:.]+[)]/ {
  split($0,a,"ts="); split(a[2],b,", wall="); split(b[2],c,"[)] ")
  if (k in ts && ts[k]+0>b[1]+0) next
  ts[k]=b[1]; stamp[k]=substr(c[1],1,8)
  n=split(c[2],v,", *")
  lux[k]=v[1]
  if (k=="front") for (i=1;i<=4;i++) rgbc[i]=(n>=6?v[i+2]:"")
  next
}
{ k="" }
END {
  for (k in ts) {
    print k "Time=" stamp[k]
    print k "Ts=" ts[k]
    if (lux[k] ~ /^[0-9]+([.][0-9]+)?$/) print k "=" lux[k]
  }
  for (i=1;i<=4;i++) if (rgbc[i] ~ /^[0-9]+([.][0-9]+)?$/)
    print "channel" substr("RGBC",i,1) "=" rgbc[i]
}'
echo uptime=$(cut -d" " -f1 /proc/uptime)

# Read-only check for the six front calibration fields. Never change persist.
cal=/mnt/vendor/persist/sensors/registry/registry/alsps_platform.cct.fac_cal
if [ -r "$cal" ]; then
  tr -d '[:space:]' < "$cal" | awk -F'}' '{
    for(i=1;i<=NF;i++) if ($i ~ /"([RGBCW]_cali|ch6)":/ && $i ~ /"data":"[0-9.]+"/) {
      count++; if ($i ~ /"data":"0([.]0+)?"/) zero++
    }
  } END {if(count==6) print "zero=" zero+0}'
fi
