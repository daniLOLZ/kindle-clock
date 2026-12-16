#!/bin/sh
. ./global_vars.sh

screen_width() {
  eips -i | awk '{for(i=1;i<NF;i++)if($i=="xres:")x=$(i+1)}END{print x}'
}

screen_height() {
  eips -i | awk '{for(i=1;i<NF;i++)if($i=="yres:")y=$(i+1)}END{print y}'
}

clear_screen() {
  $FBINK -f -c
  $FBINK -f -c
}

flush_buffer() {
  ### update framebuffer
  $FBINK -w -s
}

draw() {
  $FBINK -b "$@"
}

draw_text() {
  draw "$@"
}
