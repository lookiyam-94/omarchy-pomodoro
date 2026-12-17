# Pomodoro

A Pomodoro timer for the Omarchy bar. It runs focus and break cycles, sends a
notification when each phase ends, and shows only a small timer icon when idle.

## Install

```bash
omarchy plugin add https://github.com/lookiyam-94/omarchy-pomodoro.git --enable
omarchy bar put lookiyam.pomodoro --section right
```

## Using it

| Action | What it does |
|---|---|
| Left click | Start, pause or resume |
| Middle click | Skip to the next phase |
| Right click | Open the card: phase, big countdown, round, Start/Pause, Skip, Reset |

The bar shows `󰔛 24:13` during focus and a coffee cup with the time during
breaks. Breaks are drawn in the urgent colour, and the label dims while paused.

The default cycle is 25 minutes of focus and a 5-minute break, with a
15-minute break after every 4 rounds. When a phase ends you get a
notification and the next phase starts on its own.

The countdown is stored as an end time, so it stays correct across suspend.
When idle or paused the widget runs no timer.

## Settings

Change them with `omarchy bar set`, for example
`omarchy bar set lookiyam.pomodoro workMinutes 50`:

| Key | Default | Range |
|---|---|---|
| `workMinutes` | 25 | 1–180 |
| `shortBreakMinutes` | 5 | 1–60 |
| `longBreakMinutes` | 15 | 1–120 |
| `sessionsBeforeLongBreak` | 4 | 1–12 |
| `autoStart` | `true` | `false` waits for a click after each phase |

## Keybindings and scripts

The widget answers IPC calls, so you can bind it to keys:

```bash
omarchy-shell lookiyam.pomodoro toggle   # start / pause / resume
omarchy-shell lookiyam.pomodoro skip     # next phase
omarchy-shell lookiyam.pomodoro reset    # back to idle
omarchy-shell lookiyam.pomodoro status   # e.g. "work 24:58", "short 03:10 paused", "idle"
```

## Removing it

Disable it first, then remove it:

```bash
omarchy plugin disable lookiyam.pomodoro
omarchy plugin remove lookiyam.pomodoro
```

## License

MIT
