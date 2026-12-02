#!/bin/sh
. ./global_vars.sh
. ./system_funcs.sh

### Prep Kindle...
log " ------------- Startup ------------"

### Flags
while getopts "d:" option; do
  case "$option" in
  d) DEBUG=${OPTARG} ;;
  *) ;;
  esac
done

### No way of running this if wifi is down.
if ! is_wifi_on; then
  log "No wifi, exiting..."
  exit 1
fi
### stop processes that we don't need
#K4
#/etc/init.d/framework stop
#/etc/init.d/pmond stop
#/etc/init.d/phd stop
#/etc/init.d/cmd stop
#/etc/initd./tmd stop
#/etc/init.d/browserd stop
#/etc/init.d/webreaderd stop
#/etc/init.d/lipc-daemon stop
#/etc/init.d/powerd stop
#PW2/3
if [ "$DEBUG" -eq 0 ]; then
  log "Stopping processes..."
  stopKindleProcesses
  log "Stopped all useless processes"
fi
$FBINK -w -c -f -m -t $FONT,size=20,top=380,bottom=0,left=0,right=0 "Starting Dashboard..." >/dev/null 2>&1

sleep 1

### turn off 270 degree rotation of framebuffer device
# eval $FBROTATE

### Set lowest cpu clock
if [ "$DEBUG" -eq 0 ]; then
  echo powersave >/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor
fi
### Disable Screensaver
lipc-set-prop com.lab126.powerd preventScreenSaver 1
