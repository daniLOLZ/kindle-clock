# Needed so all files use the same var
DEBUG=0

BASE_DIR_KINDLE="/mnt/us/extensions/tasknotes_weather"
LOG_DIR="$BASE_DIR_KINDLE/logs"
LOG_FILE="$LOG_DIR/clock.log"
CURL_LOG_FILE="$LOG_DIR/curl_code.log"
ERROR_LOG_FILE="$LOG_DIR/errors.log"

# File paths
FBINK="/mnt/us/extensions/MRInstaller/bin/PW2/fbink -q"
FONT="regular=/usr/java/lib/fonts/Palatino-Regular.ttf"
FONT2="regular=/usr/java/lib/fonts/Futura-Medium.ttf"
PREFERENCES_FILE="./preferences.json"

# Communication vars
LOOP_CODE="https://raw.githubusercontent.com/daniLOLZ/kindle-clock/refs/heads/weather/loop.sh"
PREFERENCES_CODE="https://raw.githubusercontent.com/daniLOLZ/kindle-clock/refs/heads/weather/preferences.json"

TASK_SERVER=$(jq -r '.server_address' $PREFERENCES_FILE)
TASK_REMOTE_PATH=$(jq -r '.server_task_path' $PREFERENCES_FILE)
TASK_LOCAL=$(jq -r '.local_task_path' $PREFERENCES_FILE)
