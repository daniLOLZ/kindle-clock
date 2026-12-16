#!/bin/sh
. ./global_vars.sh
. ./system_funcs.sh

set -euo
exec 2>>"$ERROR_LOG_FILE"

### Flags
while getopts "d:" option; do
  case "$option" in
  d) DEBUG=${OPTARG} ;;
  *) ;;
  esac
done

fetch_code() {
  # Tried doing Cache-Control but github raw pages force max-age=300
  log_curl "$(date) Starting to fetch new code..."
  loop_sha_before=$(sha256sum loop.sh)
  log_curl "$(curl $LOOP_CODE -v -o "./loop.sh")"
  loop_sha_after=$(sha256sum loop.sh)

  if [ "$loop_sha_before" != "$loop_sha_after" ]; then
    log_curl "Updates to loop.sh detected"
  fi

  preferences_sha_before=$(sha256sum ./preferences.json)
  curl $PREFERENCES_CODE -v -o "./preferences.json"
  preferences_sha_after=$(sha256sum ./preferences.json)
  if [ "$preferences_sha_before" != "$preferences_sha_after" ]; then
    log_curl "Updates to preferences.sh detected"
  fi
  log_curl "Finished fetching new code"
}

log "Starting setup..."
sh setup.sh -d "$DEBUG"
log "Finished setup"

loop_counter=0

while true; do

  if [ "$DEBUG" = "0" ]; then
    # How can it fetch new code with the wifi off.........
    # Activate wifi
    fetch_code
  fi

  log "Starting loop $loop_counter..."
  sh loop.sh -d "$DEBUG"
  log "Finished loop $loop_counter"

  loop_counter=$((loop_counter + 1))

  if [ "$DEBUG" = "1" ]; then
    log "Exited (DEBUG)."
    exit
  fi

done
log "Exited."
