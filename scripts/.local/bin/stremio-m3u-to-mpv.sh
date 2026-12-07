#!/bin/sh
# Opens Stremio "M3U Playlist" downloads in mpv, then removes the playlist.
# Only touches small playlist*.m3u files with an #EXTM3U header.
seen=""
for f in "$HOME"/Downloads/playlist*.m3u; do
  [ -f "$f" ] || continue
  [ "$(stat -c %s "$f")" -lt 8192 ] || continue
  head -n1 "$f" | grep -q '^#EXTM3U' || continue
  url=$(grep -m1 -E '^https?://' "$f")
  rm -f "$f"
  [ -n "$url" ] || continue
  case " $seen " in *" $url "*) continue ;; esac   # same stream saved twice
  seen="$seen $url"
  systemd-run --user --collect --quiet --unit="stremio-mpv-$(date +%s%N)" \
    sh -c 'mpv --force-window=immediate --pause=no --title=Stremio --input-ipc-server=/tmp/mpv-stremio.sock "$1"; rc=$?
           [ $rc -eq 2 ] && notify-send -a Stremio -i dialog-error "Stream link is dead" "That source refused or removed the file. Pick another result (torrents are the most reliable)."
           exit 0' sh "$url"
done
