#!/usr/bin/bash

if [ $# -eq 0 ]; then
  echo "Usage: $0 {start|end}"
  exit 1
fi

cache="$HOME/.cache/gamemode/"
statefile="$cache/tlp.state"
state="performance"

tlp="tlp.service"
ppd="tlp-pd.service"
throttled="throttled.service"

case "$1" in
  start)
    echo "Starting gamemode..."
    mkdir -pv "$cache"
    if [ ! -f "$statefile" ]; then
      tlpctl get | tee "$statefile"
    fi
    tlpctl set "$state"

    cp /etc/throttled.d/gaming.conf /etc/throttled.conf
    cp /etc/thinkfan.d/gaming.yaml /etc/thinkfan.yaml
    systemctl reload thinkfan
    ;;
  end)
    echo "Ending gamemode..."
    if [ -f "$statefile" ]; then
      tlpctl set "$(cat "$statefile")"
      rm "$statefile"
    fi

    cp /etc/throttled.d/cold.conf /etc/throttled.conf
    cp /etc/thinkfan.d/quiet.yaml /etc/thinkfan.yaml
    systemctl reload thinkfan
    ;;
  *)
    echo "Invalid argument: $1"
    echo "Usage: $0 {start|end}"
    exit 1
    ;;
esac
