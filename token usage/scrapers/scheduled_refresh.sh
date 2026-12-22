#!/bin/zsh
# Daily scheduled refresh (run by the LaunchAgent com.tokenusage.refresh at 07:00).
#   Every day: scrape all sources, revenue checks, findings numbers, update the Excel model (new rows,
#              formulas, chart ranges, formatting) and rebuild the dashboard. Excel rebuild at most once per day.
#   Before each Excel update the workbook is copied to raw/backups/ (last 14 kept).
# Logs: raw/logs/refresh_<date>.log
PROJECT="$HOME/Claude Code/Token Usage tracking model"
LOGDIR="$PROJECT/raw/logs"
BACKUPS="$PROJECT/raw/backups"
WB="$PROJECT/Token-Tracker_Dec-2026.xlsx"
mkdir -p "$LOGDIR" "$BACKUPS"
TODAY=$(date +%F)
LOG="$LOGDIR/refresh_$TODAY.log"
LOCK="$LOGDIR/.refresh.lock"

# OPENROUTER_API_KEY lives in ~/.zshrc (never copied into this project)
[ -f "$HOME/.zshrc" ] && source "$HOME/.zshrc" >/dev/null 2>&1

# one run at a time
if [ -e "$LOCK" ] && kill -0 "$(cat "$LOCK")" 2>/dev/null; then
  echo "$(date '+%F %T') another refresh is running (pid $(cat "$LOCK")); exiting" >> "$LOG"
  exit 0
fi
echo $$ > "$LOCK"
trap 'rm -f "$LOCK"' EXIT

cd "$PROJECT" || exit 1
echo "=== $(date '+%F %T') scheduled refresh start" >> "$LOG"

# After the Mac wakes, Wi-Fi/DNS can take a few minutes; wait up to 10 minutes for the network (10-Dec-2026:
# a 07:07 run started before DNS was up and Vercel, Ramp and Amplifying all failed).
for i in {1..40}; do
  /usr/bin/curl -s -o /dev/null --max-time 10 https://openrouter.ai && break
  [ $i -eq 1 ] && echo "$(date '+%F %T') network not ready; waiting up to 10 minutes" >> "$LOG"
  sleep 15
done
if [ ! -e "$LOGDIR/build_$TODAY.done" ]; then
  # rolling backup of the workbook before it is changed
  [ -f "$WB" ] && cp "$WB" "$BACKUPS/Token-Tracker_Dec-2026_$TODAY.xlsx"
  RAWWB="$PROJECT/Token-Tracker_Raw-Data_Dec-2026.xlsx"
  [ -f "$RAWWB" ] && cp "$RAWWB" "$BACKUPS/Token-Tracker_Raw-Data_Dec-2026_$TODAY.xlsx"
  ls -1t "$BACKUPS"/Token-Tracker_Raw-Data_Dec-2026_20[0-9][0-9]-[0-9][0-9]-[0-9][0-9].xlsx 2>/dev/null | tail -n +15 | while read -r f; do rm -f "$f"; done
  # rotate only the dated daily copies (Token-Tracker_Dec-2026_YYYY-MM-DD.xlsx); named backups taken before manual
  # edits (e.g. ..._BEFORE-H-I-refill_2026-12-09.xlsx) are never deleted automatically
  ls -1t "$BACKUPS"/Token-Tracker_Dec-2026_20[0-9][0-9]-[0-9][0-9]-[0-9][0-9].xlsx 2>/dev/null | tail -n +15 | while read -r f; do rm -f "$f"; done
  /usr/bin/ruby scrapers/run_all.rb --build >> "$LOG" 2>&1 && touch "$LOGDIR/build_$TODAY.done"
else
  /usr/bin/ruby scrapers/run_all.rb >> "$LOG" 2>&1
fi
STATUS=$?
echo "=== $(date '+%F %T') scheduled refresh end (exit $STATUS)" >> "$LOG"
