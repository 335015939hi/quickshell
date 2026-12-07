#!/bin/sh

WALLPAPER="$1"
DARKMODE="$2"
DIR="$3"

# google chrome wallpaper
"$DIR/bin/chrome-wallpaper.sh" enable "$WALLPAPER" || "$DIR/bin/chrome-wallpaper.sh" update "$WALLPAPER"

matugen --mode "$DARKMODE" image "$WALLPAPER"

# reload KDE stuff
for change_type in 0 2 3 4 5 6; do
  dbus-send --session --type=signal /KGlobalSettings \
    org.kde.KGlobalSettings.notifyChange \
    "int32:$change_type" int32:0
done
for group in 0 1 2 3 4 5; do
  dbus-send --session --type=signal /KIconLoader \
    org.kde.KIconLoader.iconChanged "int32:$group"
done
