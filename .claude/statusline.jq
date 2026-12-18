#!/usr/bin/env -S jq -rf

# Claude Code status line: model, context use, and plan usage limits.

def pct($label):
  values | floor # values: skip fields not sent yet
  | (if . >= 80 then 31 elif . >= 50 then 33 else 32 end) as $color
  | "\($label) \u001b[\($color)m\(.)%\u001b[0m";

# A usage window's percentage and when it resets (local time in $fmt)
def limit($label; $fmt):
  (.used_percentage | pct($label))
  + (if .resets_at then " resets \(.resets_at | localtime | strftime($fmt))" else "" end);

[
  .model.display_name,
  (.context_window.used_percentage | pct("context")),
  (.rate_limits.five_hour | limit("session"; "%H:%M")),
  (.rate_limits.seven_day | limit("weekly"; "%a"))
] | join(" | ")
