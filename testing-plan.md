# Testing Plan: `lux` Shell Script

## Test Framework

[bats-core](https://github.com/bats-core/bats-core) — Bash Automated Testing System.

Install: `brew install bats-core`

Run: `bats tests/lux.bats`

## Mock Strategy

`tests/mock_pyluxa4` is a bash script placed earlier on `$PATH` than the real `python3`. The `lux` script calls `python3 -m pyluxa4 ...`, so the mock intercepts by being named `python3` and parsing the `-m pyluxa4 <subcommand>` args.

A `LUX_MOCK_MODE` environment variable controls mock behavior:

| `LUX_MOCK_MODE` | Mock behavior |
|---|---|
| _(unset)_ | Server running; all commands succeed |
| `server_down` | `api` always returns fail; `serve` starts successfully |
| `server_timeout` | `api` always returns fail even after `serve` is called |
| `cmd_fail` | Server running; commands return `status: fail` |

The mock logs which subcommands were called to a temp file so tests can assert that `serve` was or was not invoked.

## Test File Layout

```
tests/
  lux.bats          # all test cases
  mock_pyluxa4      # mock stub (chmod +x, named python3 in PATH)
```

## Test Cases

### Usage and Argument Validation (exit code 1)

| # | Command | Expected |
|---|---------|----------|
| 1 | `lux help` | Exit 0, usage text printed |
| 2 | `lux` | Exit 1 |
| 3 | `lux unknowncmd` | Exit 1 |
| 4 | `lux color` | Exit 1, missing color arg |
| 5 | `lux color badcolor` | Exit 1, invalid color |
| 6 | `lux color #GGGGGG` | Exit 1, invalid hex |
| 7 | `lux color #FF00` | Exit 1, hex too short |
| 8 | `lux strobe` | Exit 1, missing color arg |
| 9 | `lux strobe off` | Exit 1, `off` not valid for strobe |
| 10 | `lux strobe badcolor` | Exit 1, invalid color |

### Successful Commands (exit code 0)

| # | Command | Verified |
|---|---------|----------|
| 11 | `lux color red` | Exit 0 |
| 12 | `lux color off` | Exit 0; underlying call uses `color off` not `off` |
| 13 | `lux color #FF0000` | Exit 0, valid hex |
| 14 | `lux color #ff0000` | Exit 0, lowercase hex accepted |
| 15 | `lux off` | Exit 0; underlying call uses `off` command |
| 16 | `lux strobe red` | Exit 0 |
| 17 | `lux strobe #FF0000` | Exit 0 |
| 18 | `lux police` | Exit 0; underlying call uses `pattern police --repeat 0` |

### Server Lifecycle (exit code 2)

| # | Scenario | Expected |
|---|----------|----------|
| 19 | Server already running | Exit 0; `serve` never called |
| 20 | Server not running | Exit 0; `serve` called, then command runs |
| 21 | Server start timeout | `LUX_MOCK_MODE=server_timeout`; exit 2 after `SERVER_RETRY_COUNT` retries |
| 22 | Retry count respected | Verify exactly `SERVER_RETRY_COUNT` polling attempts before giving up |

### Command Failures (exit code 3)

| # | Scenario | Expected |
|---|----------|----------|
| 23 | pyluxa4 returns `status: fail` | `LUX_MOCK_MODE=cmd_fail`; exit 3 |

### Verbose Flag

| # | Command | Expected |
|---|---------|----------|
| 24 | `lux --verbose color red` | Exit 0; full pyluxa4 response printed |
| 25 | `lux --verbose color badcolor` | Exit 1; error before server call, no response to print |
| 26 | `lux --verbose color red` with `cmd_fail` | Exit 3; full error response printed |
| 27 | `lux color red` (no verbose) on success | Exit 0; pyluxa4 response NOT printed |

### Environment and Infrastructure

| # | Scenario | Expected |
|---|----------|----------|
| 28 | `~/.lux` does not exist | Dir created automatically on first run |
| 29 | `LUX_PORT` env override | Script uses overridden port in all pyluxa4 calls |
| 30 | `LUX_RETRY_COUNT=1` | Server timeout fails after exactly 1 retry |

## Test Setup and Teardown

Each test:
- Sets `PATH=tests:$PATH` to activate the mock
- Sets `LUX_LOG_DIR` to a temp directory under `/tmp/` to avoid polluting `~/.lux`
- Cleans up the temp log dir in teardown

## Running Tests

```bash
# Install bats if needed
brew install bats-core

# Run all tests
bats tests/lux.bats

# Run with verbose output
bats --verbose-run tests/lux.bats

# Run a single test by name
bats --filter "Server not running" tests/lux.bats
```
