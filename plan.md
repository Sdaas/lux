# Implementation Plan: `lux` Shell Script

## Overview

A shell script wrapper around `pyluxa4` that manages the server lifecycle and sends commands to control a Luxafor device.

## File Layout

```
/Users/sdaas/dev/lux/
  lux                 # the script (chmod +x)
  plan.md             # this file
  testing-plan.md     # test plan
  README.md           # usage and setup docs
  tests/
    lux.bats          # bats test suite
    mock_pyluxa4      # mock pyluxa4 stub (chmod +x)

~/.lux/
  server.pid
  server.log
```

## Configuration Constants

All configuration lives at the top of the script and can be overridden by environment variables:

```bash
PORT="${LUX_PORT:-5001}"
TOKEN="${LUX_TOKEN:-batsignal}"
LOG_DIR="${LUX_LOG_DIR:-${HOME}/.lux}"
SERVER_RETRY_COUNT="${LUX_RETRY_COUNT:-3}"
SERVER_RETRY_SLEEP="${LUX_RETRY_SLEEP:-5}"
```

## Exit Codes

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | Usage error (bad args, missing args, unknown command) |
| 2 | Server error (failed to start, timeout, unreachable) |
| 3 | Command error (pyluxa4 returned `status: fail`) |

## Supported Commands

```
lux [--verbose] <command> [args]

Commands:
  help
  color <red|blue|green|cyan|magenta|yellow|white|off|#RRGGBB>
  strobe <red|blue|green|cyan|magenta|yellow|white|#RRGGBB>
  off
  police
```

## Command → pyluxa4 Mapping

| `lux` command | Underlying pyluxa4 call |
|---|---|
| `color <c>` | `pyluxa4 color <c> --token $TOKEN --port $PORT` |
| `color off` | `pyluxa4 color off --token $TOKEN --port $PORT` |
| `off` | `pyluxa4 off --token $TOKEN --port $PORT` |
| `strobe <c>` | `pyluxa4 strobe <c> --token $TOKEN --port $PORT` |
| `police` | `pyluxa4 pattern police --repeat 0 --token $TOKEN --port $PORT` |

## Color Validation

- `color`: accepts `red blue green cyan magenta yellow white off` and `#RRGGBB` hex pattern
- `strobe`: same set **minus** `off`

## Implementation Steps

Steps are listed in dependency order — implement top to bottom.

### 1. Shebang and strict mode
```bash
#!/usr/bin/env bash
set -euo pipefail
```

### 2. Constants block
All config vars at top of file, supporting env var overrides (see above).

### 3. `usage()`
Print command help to stdout, exit 0.

### 4. `log()` and `log_verbose()`
`log` always prints to stderr. `log_verbose` only prints when `VERBOSE=1`.

### 5. `ensure_log_dir()`
`mkdir -p "$LOG_DIR"` — called once at startup.

### 6. `check_server()`
Runs `python3 -m pyluxa4 api --port $PORT`, checks output for `'status': 'success'`. Returns 0 if running, 1 if not.

### 7. `start_server()`
```bash
nohup python3 -m pyluxa4 serve --token "$TOKEN" --port "$PORT" \
  >> "$LOG_DIR/server.log" 2>&1 &
echo $! > "$LOG_DIR/server.pid"
```

### 8. `wait_for_server()`
Polls `check_server` up to `$SERVER_RETRY_COUNT` times with `$SERVER_RETRY_SLEEP` second sleeps between attempts. Exits 2 with an error message on timeout.

### 9. `ensure_server()`
Orchestrates: `check_server` → if not running, `start_server` → `wait_for_server`.

### 10. `validate_color()`
Validates a color argument against the allowed list and `#[0-9A-Fa-f]{6}` hex regex. Accepts a `--no-off` flag for use by strobe. Exits 1 with an error on invalid input.

### 11. `run_pyluxa4()`
Runs a pyluxa4 command with `--token` and `--port`, captures full output, passes to `check_result`.

### 12. `check_result()`
Parses `status` field from pyluxa4 output. Exits 3 on `fail`. With `VERBOSE=1`, always prints full response; without it, only prints on failure.

### 13. Command functions
One function per command — validates args, then calls `run_pyluxa4`:
- `cmd_color()`
- `cmd_strobe()`
- `cmd_off()`
- `cmd_police()`

### 14. `parse_args()`
Strips `--verbose` flag (sets `VERBOSE=1`), routes to the appropriate `cmd_*` function or calls `usage`.

### 15. `main()`
Calls `ensure_log_dir`, then `parse_args "$@"`.

## README.md Contents

- Prerequisites (hidapi, pyluxa4, bats-core)
- Installation and setup (AirPlay port conflict note)
- Usage with examples for each command
- Configuration (env var overrides for port, token, retries)
- Running tests (`bats tests/lux.bats`)
- Troubleshooting (log location, killing a stuck server)
