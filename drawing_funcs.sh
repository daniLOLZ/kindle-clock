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

_draw() {
  _remaining=$#
  while [ "$_remaining" -gt 0 ]; do
    _remaining=$((_remaining - 1))
    case "$1" in
    --background_color)
      _val=$2
      shift 2
      _remaining=$((_remaining - 1))
      set -- "$@" "-B" "$_val"
      ;;
    --geometry)
      _val=$2
      shift 2
      _remaining=$((_remaining - 1))
      set -- "$@" "-k" "$_val"
      ;;
    --multiline)
      shift
      set -- "$@" "-m"
      ;;
    --center_h)
      shift
      set -- "$@" "-M"
      ;;
    --outline)
      shift
      set -- "$@" "-O"
      ;;
    --invert)
      shift
      set -- "$@" "-p"
      ;;
    *)
      set -- "$@" "$1"
      shift
      ;;
    esac
  done
  $FBINK -b "$@"
}

draw_text() {
  _text=$1
  shift
  _font=$FONT2
  _size=10
  _top=""
  _bottom=""
  _left=""
  _right=""
  _remaining=$#
  while [ "$_remaining" -gt 0 ]; do
    _remaining=$((_remaining - 1))
    case "$1" in
    --font)
      _font=$2
      shift 2
      _remaining=$((_remaining - 1))
      ;;
    --size)
      _size=$2
      shift 2
      _remaining=$((_remaining - 1))
      ;;
    --top)
      _top=$2
      shift 2
      _remaining=$((_remaining - 1))
      ;;
    --bottom)
      _bottom=$2
      shift 2
      _remaining=$((_remaining - 1))
      ;;
    --left)
      _left=$2
      shift 2
      _remaining=$((_remaining - 1))
      ;;
    --right)
      _right=$2
      shift 2
      _remaining=$((_remaining - 1))
      ;;
    *)
      set -- "$@" "$1"
      shift
      ;;
    esac
  done
  _spec="$_font,size=$_size"
  [ -n "$_top" ] && _spec="$_spec,top=$_top"
  [ -n "$_bottom" ] && _spec="$_spec,bottom=$_bottom"
  [ -n "$_left" ] && _spec="$_spec,left=$_left"
  [ -n "$_right" ] && _spec="$_spec,right=$_right"
  _draw "$@" -t "$_spec" "$_text"
}

draw_line() {
  _top=""
  _left=""
  _width=""
  _height=""
  _color=""
  _margin=""
  while [ $# -gt 0 ]; do
    case "$1" in
    --top)
      _top=$2
      shift 2
      ;;
    --left)
      _left=$2
      shift 2
      ;;
    --width)
      _width=$2
      shift 2
      ;;
    --height)
      _height=$2
      shift 2
      ;;
    --background_color)
      _color=$2
      shift 2
      ;;
    --clear-margin)
      _margin=$2
      shift 2
      ;;
    *) shift ;;
    esac
  done
  if [ -n "$_margin" ]; then
    _draw --geometry "top=$((_top - _margin)),left=$((_left - _margin)),width=$((_width + 2 * _margin)),height=$((_height + 2 * _margin))"
  fi
  _geometry="top=$_top,left=$_left,width=$_width,height=$_height"
  if [ -n "$_color" ]; then
    _draw --background_color "$_color" --geometry "$_geometry"
  else
    _draw --geometry "$_geometry"
  fi
}

draw_image() {
  _path=""
  _x=0
  _y=0
  while [ $# -gt 0 ]; do
    case "$1" in
    --path)
      _path=$2
      shift 2
      ;;
    --x)
      _x=$2
      shift 2
      ;;
    --y)
      _y=$2
      shift 2
      ;;
    *) shift ;;
    esac
  done
  eips -g "$_path" -x "$_x" -y "$_y"
}
