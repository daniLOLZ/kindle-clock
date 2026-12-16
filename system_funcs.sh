#!/bin/sh
. ./global_vars.sh

NIGHT_START="$(jq '.night_start' $PREFERENCES_FILE)"
NIGHT_END="$(jq '.night_end' $PREFERENCES_FILE)"
TIMEZONE_OFFSET="$(jq '.timezone_offset' $PREFERENCES_FILE)" # i hate timezones
SLEEP_SECS_MIN=1800

BATTERY_VOLTAGE="/sys/devices/system/wario_battery/wario_battery0/battery_voltage"
BATTERY_MAH="/sys/devices/system/wario_battery/wario_battery0/battery_mAH"
BATTERY_CAPACITY="/sys/devices/system/wario_battery/wario_battery0/battery_capacity"

log() {
  if [ "$#" -le 1 ]; then
    echo "[INFO]: $(date '+%Y-%m-%d_%H:%M:%S'): $1" >>$LOG_FILE
  else
    echo "[$2]: $(date '+%Y-%m-%d_%H:%M:%S'): $1" >>$LOG_FILE
  fi
}

log_curl() {
  if [ "$#" -le 1 ]; then
    echo "[INFO]: $(date '+%Y-%m-%d_%H:%M:%S'): $1" >>$CURL_LOG_FILE
  else
    echo "[$2]: $(date '+%Y-%m-%d_%H:%M:%S'): $1" >>$CURL_LOG_FILE
  fi
}

stopKindleProcesses() {
  # Stop useless processes
  stop framework
  stop lab126_gui
  stop otaupd
  stop phd
  stop tmd
  stop x
  stop todo
  stop sshd
  # stop mcsd
  # Cercane altri da bruciare con ps
}

is_wifi_on() {
  retval=$(lipc-get-prop com.lab126.wifid cmState | grep -c -e "CONNECTED")
  if [ "$retval" -eq 0 ]; then
    return 1
  else
    return 0
  fi
}

get_wifi_state() {
  return "$(lipc-get-prop com.lab126.wifid cmState)"
}

enable_wifi() {
  lipc-set-prop com.lab126.cmd wirelessEnable 1
  # ifconfig wlan0 up
  start wifid
  # fi
  TRYCNT=0
  export NOWIFI=0

  log "Enabling Wifi"
  ### Wait for wifi to come up
  while ! is_wifi_on; do
    if [ ${TRYCNT} -gt 30 ]; then
      ### waited long enough
      log "No Wifi... ($TRYCNT)"
      NOWIFI=1
      break
    fi
    WIFISTATE=get_wifi_state
    log "Waiting for Wifi... (try $TRYCNT: $WIFISTATE)"
    ### Are we stuck in READY state?
    if [ "$WIFISTATE" = "READY" ]; then
      ### we have to reconnect
      log "Reconnecting to Wifi..."
      /usr/bin/wpa_cli -i wlan0 reconnect

      ### Could also be that kindle forgot the wpa ssid/psk combo
      #if [ wpa_cli status | grep INACTIVE | wc -l ]; then...
    fi
    ### Are we stuck in NA state, whatever that is?
    if [ "$WIFISTATE" = "NA" ]; then
      # Try disabling and reenabling???
      log "Apparently stuck in NA state, checking wifid"
      log "$(status wifid)"
    fi
    sleep 1
    TRYCNT=$((TRYCNT + 1))
  done
  log "wifiEnabled? $(is_wifi_on)"
  log "wifi: $(get_wifi_state)"
  # log "wifi status: $(wpa_cli status)"
}

disable_wifi() {

  log "Disabling Wifi"
  if [ "$DEBUG" = "1" ]; then
    return
  fi
  if ! is_wifi_on; then
    # log "Before disabling: $(lipc-get-prop com.lab126.wifid cmState), $(lipc-get-prop com.lab126.cmd wirelessEnable), $(wpa_cli status)"
    lipc-set-prop com.lab126.cmd wirelessEnable 0
    # ifconfig wlan0 down
    stop wifid
    # log "After disabling: $(lipc-get-prop com.lab126.wifid cmState), $(lipc-get-prop com.lab126.cmd wirelessEnable), $(wpa_cli status)"
  fi
}

# Needs NIGHT_END, NIGHT_START, TIMEZONE_OFFSET
sleep_until_next_draw() {
  if [ "$DEBUG" = "1" ]; then
    return
  fi
  ### Set Wakeuptimer
  #echo 0 > /sys/class/rtc/rtc1/wakealarm
  #echo ${WAKEUP_TIME} > /sys/class/rtc/rtc1/wakealarm
  NOW=$(date +%s)

  WAKEUP_TIME=$((((NOW + 3599) / 3600) * 3600)) # Hack to get next hour
  # Don't update at night
  if [ "$HOUR" -ge "$NIGHT_START" ] && [ "$HOUR" -lt "$NIGHT_END" ]; then
    WAKEUP_TIME=$(((((NOW / 86400) * 24) + NIGHT_END - TIMEZONE_OFFSET) * 3600)) # Get NIGHT_END of the current day
  fi

  SLEEP_SECS=$((WAKEUP_TIME - NOW))

  # If there's a problem with the calculation (e.g. time drift), try a minute later
  if [ $SLEEP_SECS -lt 5 ]; then
    log "Sleep time set for too low a value of $SLEEP_SECS s, raising it to $SLEEP_SECS_MIN"
    SLEEP_SECS=$SLEEP_SECS_MIN
  fi

  rtcwake -d /dev/rtc1 -m no -s "$SLEEP_SECS"

  log "Going to sleep for $SLEEP_SECS s"
  ### Go into Suspend to Memory (STR)
  echo "mem" >/sys/power/state
}
