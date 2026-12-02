#!/bin/sh

case "$(dunstctl is-paused 2>/dev/null)" in
  true)
    printf '%s\n' '󰂛' '勿扰已开启 · 点击恢复通知' 'active'
    ;;
  false)
    printf '%s\n' '󰂚' '勿扰已关闭 · 点击暂停通知'
    ;;
  *)
    printf '%s\n' '?' '无法读取 Dunst 状态'
    ;;
esac
