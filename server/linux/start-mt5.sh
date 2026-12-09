#!/bin/sh
# Started by mt5.service. Runs the FP Markets MT5 terminal under Wine on
# the VNC desktop. Kept as a script so the Windows path needs no systemd
# backslash escaping.
export DISPLAY=:1
export WINEPREFIX=/home/trader/.mt5
export WINEDEBUG=-all

# Guard (2026-12-09): MT5 downloads new builds into liveupdate/mt5clw64.<build>
# and tries to install them at start. Under systemd + Wine that loops (the
# updater gets killed, then asks for a Windows admin login), so MT5 never comes
# up. Move any downloaded update aside first; MT5 then starts on its current build.
HELD=/home/trader/mt5-updates-held
for f in "$WINEPREFIX"/drive_c/users/*/AppData/Roaming/MetaQuotes/Terminal/*/liveupdate/mt5clw64.*; do
    [ -e "$f" ] || continue
    mkdir -p "$HELD"
    mv -f "$f" "$HELD/" && echo "start-mt5.sh: held MT5 update $(basename "$f") in $HELD"
done

exec /usr/bin/wine "C:\\Program Files\\FP Markets MetaTrader 5\\terminal64.exe"
