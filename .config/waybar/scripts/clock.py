#!/usr/bin/env python3
import datetime, json, locale, os, pathlib, sys
import nepali_datetime

state = pathlib.Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "waybar-clock-alt"

if sys.argv[1:] == ["toggle"]:
    state.unlink() if state.exists() else state.touch()
    sys.exit()

locale.setlocale(locale.LC_TIME, "")
now = datetime.datetime.now()
bs = nepali_datetime.date.from_datetime_date(now.date())

print(json.dumps({
    "text": now.strftime("%A" if state.exists() else "%I:%M %p"),
    "tooltip": f"AD: {now:%B %d %Y}\nBS: {bs.strftime('%B %d %Y')}",
}))