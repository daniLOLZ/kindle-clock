#!/bin/sh
. ./global_vars.sh
. ./system_funcs.sh
. ./drawing_funcs.sh

# Constants for function
CITY="$(jq '.city' $PREFERENCES_FILE)"

# Constants for drawing
SCREEN_WIDTH="$(screen_width)"
SCREEN_HEIGHT="$(screen_height)"
COLUMNS="$(jq '.columns' $PREFERENCES_FILE)"
ROWS="$(jq '.rows' $PREFERENCES_FILE)"
MAX_TASKS=$((COLUMNS * ROWS - 1))
THIN_THICKNESS=2
OUTER_PADDING=8
BOX_Y_OFFSET=11
BOX_X_OFFSET=5
PL_SEPARATION=5
PL_SHRINKING=7
PL_MARGIN=2
LINE_WHITESPACE=10
X_TOP_EDGE_PERCENT=$(jq '.task_top_edge_percent' $PREFERENCES_FILE)
GRID_Y_START=$(awk "BEGIN {printf \"%d\", $X_TOP_EDGE_PERCENT * $SCREEN_HEIGHT}")
GRID_Y_END=$((SCREEN_HEIGHT - 10))
GRID_X_START=$((OUTER_PADDING))
GRID_X_END=$((SCREEN_WIDTH - GRID_X_START))
COLUMN_WIDTH=$(((GRID_X_END - GRID_X_START - THIN_THICKNESS) / COLUMNS))
ROW_HEIGHT=$(((GRID_Y_END - GRID_Y_START - THIN_THICKNESS) / ROWS))
PRIORITY_WIDTH=$((PL_SEPARATION * 2 + THIN_THICKNESS))

#PW2 binaries
# FBROTATE="echo 270 > /sys/devices/platform/imx_epdc_fb/graphics/fb0/rotate"
# BACKLIGHT="/sys/devices/platform/imx-i2c.0/i2c-0/0-003c/max77696-bl.0/backlight/max77696-bl/brightness"
# TEMP_SENSOR="/sys/devices/platform/imx-i2c.0/i2c-0/0-003c/max77696-battery.0/power_supply/max77696-battery/temp"

# Paths and binaries
CONVERT="/mnt/us/linkss/bin/convert"
FRIEND_PATH="/mnt/us/images/tails_logo_small_bg.png"
WEATHER_PATH="/mnt/us/images/weather.png"
WEATHER_PATH_CROPPED="/mnt/us/images/weather_cropped.png"

priority_to_level() {
  case "$1" in
  highest) echo "5" ;;
  high) echo "4" ;;
  medium) echo "3" ;;
  low) echo "2" ;;
  *) echo "1" ;;
  esac
}

update_tasks() {
  log "Updating tasks..."
  if scp -i ./server_scp -o ConnectTimeout=5 -o BatchMode=yes -v \
    "$TASK_SERVER:$TASK_REMOTE_PATH" "$TASK_LOCAL"; then
    log "Fetched task JSON from server via scp."
  else
    log "Could not scp tasks from server, keeping old data." "WARN"
    if [ ! -f "$TASK_LOCAL" ]; then
      TASKS_str=""
      num_tasks=0
      return
    fi
  fi

  if ! jq empty "$TASK_LOCAL"; then
    log "WARN: tasks.json is not valid JSON, keeping old data."
    return
  fi

  TASKS_str=$(jq -r '.[] | select(.status == "next-action") | "\(.name)|\(.priority)"' "$TASK_LOCAL" | while IFS='|' read -r name priority; do
    level=$(priority_to_level "$priority")
    printf '%s\n%s\n0\n' "$name" "$level"
  done)

  # 3 is name, priority, subtask number
  #TODO add subtask numbers for tasknotes
  num_tasks=$(($(printf '%s\n' "$TASKS_str" | wc -l) / 3))
  log "Got $num_tasks tasks from extractor."
  log "Tasks updated."
}

draw_task() {
  current_position=$1
  current_column=$((current_position % COLUMNS))
  current_row=$((current_position / COLUMNS))

  # Calculate task variables

  ## Indices to get the data for the current task from the TASKS_str string
  ## These are 1-indexed because sed starts counting with 1, smh
  current_task_title_index=$((current_position * 3 + 1))
  current_priority_line_index=$((current_task_title_index + 1))
  current_subtask_line_index=$((current_task_title_index + 2))

  text=$(echo "$TASKS_str" | sed -n "${current_task_title_index} p")
  priority=$(echo "$TASKS_str" | sed -n "${current_priority_line_index} p")
  subtasks_count=$(echo "$TASKS_str" | sed -n "${current_subtask_line_index} p")

  ## Limits for the current task text
  text_X_start=$((GRID_X_START + THIN_THICKNESS + current_column * COLUMN_WIDTH + PRIORITY_WIDTH + BOX_X_OFFSET))
  text_X_end=$(((COLUMNS - current_column - 1) * COLUMN_WIDTH + GRID_X_START + THIN_THICKNESS + PRIORITY_WIDTH + BOX_X_OFFSET))
  text_Y_start=$((GRID_Y_START + THIN_THICKNESS + BOX_Y_OFFSET + current_row * ROW_HEIGHT))
  text_Y_end=$(((ROWS - current_row - 1) * ROW_HEIGHT + (SCREEN_HEIGHT - GRID_Y_END) + LINE_WHITESPACE / 2))
  pl_start=$((text_X_start - PRIORITY_WIDTH))
  pl_end=$((SCREEN_WIDTH - text_X_end))

  ## Add checkerboard pattern
  if [ "$(((current_column + current_row) % 2))" -eq 0 ]; then
    color_bg="GRAYD"
  else
    color_bg="WHITE"
  fi

  draw_rect --background_color "$color_bg" --top $((text_Y_start - BOX_Y_OFFSET / 2)) --left $pl_start --width $((COLUMN_WIDTH - LINE_WHITESPACE)) --height $((ROW_HEIGHT - LINE_WHITESPACE))
  draw_text "$text" --size 10 --top $text_Y_start --bottom $text_Y_end --left $text_X_start --right $text_X_end --outline --center_h --center_v

  # Add priority lines
  priority_inc=1
  cur_priority_line_top=$((text_Y_start - BOX_Y_OFFSET / 2 + PL_MARGIN))
  cur_priority_line_height=$((ROW_HEIGHT - LINE_WHITESPACE - 2 * PL_MARGIN))
  while [ "$priority_inc" -lt "$priority" ]; do

    draw_rect --background_color BLACK --top $cur_priority_line_top --left $((pl_start + PL_SEPARATION * (priority_inc - 1))) --width $THIN_THICKNESS --height $cur_priority_line_height
    draw_rect --background_color BLACK --top $cur_priority_line_top --left $((pl_end + PL_SEPARATION * (4 - priority_inc - 1))) --width $THIN_THICKNESS --height $cur_priority_line_height

    priority_inc=$((priority_inc + 1))
    cur_priority_line_top=$((cur_priority_line_top + PL_SHRINKING))
    cur_priority_line_height=$((cur_priority_line_height - 2 * PL_SHRINKING))

  done

  # Add subtask count (inactive for now)
  if [ "$subtasks_count" -gt 0 ]; then
    draw_text "+$subtasks_count" --size 6 --top $((text_Y_start + ROW_HEIGHT - 31)) --bottom $text_Y_end --left $((text_X_start + COLUMN_WIDTH - 40)) --right $((text_X_end - PRIORITY_WIDTH)) --invert --center_h --background_color "$color_bg"
  fi
}

draw_tasks() {
  current_position=0

  # Edge separation lines (clear band + line in one call), drawn before the
  # grid so the widened clear band does not erase grid content
  draw_rect --background_color BLACK --top $GRID_Y_START --left $GRID_X_START --width $THIN_THICKNESS --height $((GRID_Y_END - GRID_Y_START)) --clear-margin $GRID_X_START
  draw_rect --background_color BLACK --top $GRID_Y_START --left $((GRID_X_END - THIN_THICKNESS)) --width $THIN_THICKNESS --height $((GRID_Y_END - GRID_Y_START)) --clear-margin $((SCREEN_WIDTH - GRID_X_END))

  while [ "$current_position" -lt "$num_tasks" ] && [ "$current_position" -lt "$MAX_TASKS" ]; do
    draw_task "$current_position"
    current_position=$((current_position + 1))
  done

  # Horizontal lines
  draw_rect --background_color BLACK --top $GRID_Y_START --left $GRID_X_START --width $((SCREEN_WIDTH - 2 * GRID_X_START)) --height $THIN_THICKNESS
  draw_rect --background_color BLACK --top $GRID_Y_END --left $GRID_X_START --width $((SCREEN_WIDTH - 2 * GRID_X_START)) --height $THIN_THICKNESS
  # Clear space after the grid
  draw_rect --top $((GRID_Y_END + THIN_THICKNESS)) --left $GRID_X_START --width $((SCREEN_WIDTH - 2 * GRID_X_START)) --height $((SCREEN_HEIGHT - GRID_Y_END - THIN_THICKNESS))

}

update_weather() {
  log "Updating weather..."
  curl --output "${WEATHER_PATH}" "v2.wttr.in/${CITY}_q.png"

  img_height=$((GRID_Y_START - 10))
  img_width=$((SCREEN_WIDTH - 2 * OUTER_PADDING))
  $CONVERT $WEATHER_PATH -strip -negate -colorspace gray -gamma 0.2 -crop ${img_width}x${img_height}+0+16 "$WEATHER_PATH_CROPPED"
  cp $WEATHER_PATH "${WEATHER_PATH}_${HOUR}" # Store a circular buffer of images for debug purposes

  log "Weather updated."
}

draw_weather() {
  draw_image --path "$WEATHER_PATH_CROPPED" --x $OUTER_PADDING --y 5
}

update_times() {
  HOUR=$(date "+%H")
  MINUTE=$(date "+%M")
  DATE=$(date '+%A %-d %B %Y')
  # Inefficient but who cares
  DATE=$(echo "$DATE" | sed -e "s/Monday/Lunedì/g" -e "s/Tuesday/Martedì/g" -e "s/Wednesday/Mercoledì/g" -e "s/Thursday/Giovedì/g" -e "s/Friday/Venerdì/g" -e "s/Saturday/Sabato/g" -e "s/Sunday/Domenica/g" -e "s/January/Gennaio/g" -e "s/February/Febbraio/g" -e "s/March/Marzo/g" -e "s/April/Aprile/g" -e "s/May/Maggio/g" -e "s/June/Giugno/g" -e "s/July/Luglio/g" -e "s/August/Agosto/g" -e "s/September/Settembre/g" -e "s/October/Ottobre/g" -e "s/November/Novembre/g" -e "s/December/Dicembre/g")
}

update_battery() {
  BAT=$(cat "$BATTERY_CAPACITY")
}

update_globals() {
  update_times
  update_battery
}

draw_additional() {
  tile_X_start=$((GRID_X_START + THIN_THICKNESS + (COLUMNS - 1) * COLUMN_WIDTH + PRIORITY_WIDTH + BOX_X_OFFSET))
  tile_Y_start=$((GRID_Y_START + THIN_THICKNESS + BOX_Y_OFFSET + (ROWS - 1) * ROW_HEIGHT))
  tile_box_left=$((tile_X_start - PRIORITY_WIDTH))
  tile_box_top=$((tile_Y_start - BOX_Y_OFFSET / 2))
  tile_box_height=$((ROW_HEIGHT - LINE_WHITESPACE))
  tile_padding=$((tile_box_height / 10))

  # Draw battery
  draw_text "$BAT%" --size 12 --top $((tile_box_top + tile_box_height * 1 / 4)) --bottom 0 --left $((tile_box_left + tile_padding)) --right 0 --outline

  # Draw update hour
  draw_text "$HOUR:$MINUTE" --font "$FONT" --size 8 --top $((tile_box_top + tile_box_height * 3 / 5)) --bottom 0 --left $((tile_box_left + tile_padding)) --right 0 --outline

  # Draw no wifi notice
  if [ "$NOWIFI" = "1" ]; then
    draw_text "No Wifi!" --size 20 --top $OUTER_PADDING --bottom 0 --left $OUTER_PADDING --right $OUTER_PADDING --center_h
  fi

  # Draw a friend
  friend_height=$($CONVERT "$FRIEND_PATH" -format "%h" info: 2>/dev/null)
  [ -n "$friend_height" ] || friend_height=0
  draw_image --path "$FRIEND_PATH" --x $((tile_box_left + (COLUMN_WIDTH - LINE_WHITESPACE) / 2)) --y $((tile_box_top + (tile_box_height - friend_height) / 2))
}

draw_hourly() {

  # Add tasks in a grid
  draw_tasks
  # Draw the weather
  draw_weather
  # Draw the easily obtained stuff
  draw_additional

  flush_buffer
}

draw_updating_text() {
  draw_text "Updating..." --size 16 --top 10 --bottom 0 --left 0 --right 0 --center_h
  flush_buffer
}
set_time() {
  ntpdate -s it.pool.ntp.org
}

main() {
  # Draw that update is in progress
  draw_updating_text

  ## Wakeup
  if ! is_wifi_on; then
    enable_wifi
  fi

  ## Update values
  if is_wifi_on; then
    log "Setting time..."
    set_time
    log "Fetching hourly data"
    update_tasks
    update_weather

    # Keep WiFi up as little as possible
    disable_wifi
  fi
  update_globals

  ## Draw updated data
  clear_screen
  draw_hourly

  ## Set next wakeup time
  sleep_until_next_draw
}

### Flags
while getopts "d:" option; do
  case "$option" in
  d) DEBUG=${OPTARG} ;;
  *) ;;
  esac
done

main
