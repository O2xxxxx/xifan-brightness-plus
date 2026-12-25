[ "$(getprop ro.product.model)" = PJD110 ] || abort "仅支持 PJD110"
case "$(getprop ro.build.display.id)" in
  PJD110_17.*) ;;
  *) abort "仅支持 ColorOS 17" ;;
esac
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
