#!/bin/sh
. ./global_vars.sh

clear_screen() {
  $FBINK -f -c
  $FBINK -f -c
}

flush_buffer() {
  ### update framebuffer
  $FBINK -w -s
}
