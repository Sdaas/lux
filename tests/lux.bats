#!/usr/bin/env bats
# Test suite for the lux script.
# Requires: bats-core (brew install bats-core)
# Run: bats tests/lux.bats

REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
LUX="${REPO_ROOT}/lux"
MOCK="${REPO_ROOT}/tests/mock_pyluxa4"

setup() {
    TEST_DIR="$(mktemp -d /tmp/lux_test_XXXXXX)"
    export LUX_LOG_DIR="${TEST_DIR}"
    export LUX_RETRY_COUNT=3
    export LUX_RETRY_SLEEP=0
    export LUX_PORT=15001
    export LUX_TOKEN=testtoken
    export PYLUXA4_CMD="${MOCK}"
    export LUX_MOCK_MODE="normal"
}

teardown() {
    rm -rf "${TEST_DIR}"
}

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
assert_exit() {
    local expected="$1"
    if [[ "${status}" -ne "${expected}" ]]; then
        echo "Expected exit ${expected}, got ${status}"
        echo "Output: ${output}"
        return 1
    fi
}

assert_output_contains() {
    if ! echo "${output}" | grep -q "$1"; then
        echo "Expected output to contain: $1"
        echo "Actual output: ${output}"
        return 1
    fi
}

assert_output_not_contains() {
    if echo "${output}" | grep -q "$1"; then
        echo "Expected output NOT to contain: $1"
        echo "Actual output: ${output}"
        return 1
    fi
}

call_log_contains() {
    grep -q "$1" "${TEST_DIR}/mock_calls.log" 2>/dev/null
}

call_log_not_contains() {
    ! grep -q "$1" "${TEST_DIR}/mock_calls.log" 2>/dev/null
}

# ---------------------------------------------------------------------------
# 1. Usage and help
# ---------------------------------------------------------------------------
@test "lux help exits 0 and prints usage" {
    run "${LUX}" help
    assert_exit 0
    assert_output_contains "Usage: lux"
    assert_output_contains "color"
    assert_output_contains "strobe"
    assert_output_contains "police"
}

@test "lux with no args exits 1" {
    run "${LUX}"
    assert_exit 1
}

@test "lux --verbose with no command exits 1" {
    run "${LUX}" --verbose
    assert_exit 1
}

@test "lux --help exits 0 and prints usage" {
    run "${LUX}" --help
    assert_exit 0
    assert_output_contains "Usage: lux"
}

@test "lux --help does not touch the filesystem" {
    # Remove the log dir entirely — help must not attempt to create it
    rm -rf "${TEST_DIR}"
    run "${LUX}" --help
    assert_exit 0
    [[ ! -d "${TEST_DIR}" ]]
}

@test "lux help does not touch the filesystem" {
    rm -rf "${TEST_DIR}"
    run "${LUX}" help
    assert_exit 0
    [[ ! -d "${TEST_DIR}" ]]
}

@test "lux with unknown command exits 1" {
    run "${LUX}" unknowncmd
    assert_exit 1
    assert_output_contains "Unknown command"
}

@test "LOG_DIR exists as a file: exits with clear error" {
    # Simulate ~/.lux being a file instead of a directory
    rm -rf "${TEST_DIR}"
    touch "${TEST_DIR}"
    run "${LUX}" color red
    assert_exit 2
    assert_output_contains "not a directory"
}

# ---------------------------------------------------------------------------
# 2. Color argument validation (exits before server call)
# ---------------------------------------------------------------------------
@test "lux color with no arg exits 1" {
    run "${LUX}" color
    assert_exit 1
    assert_output_contains "requires a color argument"
}

@test "lux color with invalid name exits 1" {
    run "${LUX}" color badcolor
    assert_exit 1
    assert_output_contains "Invalid color"
}

@test "lux color with invalid hex exits 1" {
    run "${LUX}" color "#GGGGGG"
    assert_exit 1
    assert_output_contains "Invalid color"
}

@test "lux color with short hex exits 1" {
    run "${LUX}" color "#FF00"
    assert_exit 1
    assert_output_contains "Invalid color"
}

# ---------------------------------------------------------------------------
# 3. Strobe argument validation
# ---------------------------------------------------------------------------
@test "lux strobe with no arg exits 1" {
    run "${LUX}" strobe
    assert_exit 1
    assert_output_contains "requires a color argument"
}

@test "lux strobe off exits 1 (off not valid for strobe)" {
    run "${LUX}" strobe off
    assert_exit 1
    assert_output_contains "Invalid color"
}

@test "lux strobe with invalid color exits 1" {
    run "${LUX}" strobe badcolor
    assert_exit 1
    assert_output_contains "Invalid color"
}

# Validation errors should not reach the server
@test "lux color with invalid arg does not call server" {
    run "${LUX}" color badcolor
    assert_exit 1
    call_log_not_contains "color"
}

@test "lux strobe with invalid arg does not call server" {
    run "${LUX}" strobe badcolor
    assert_exit 1
    call_log_not_contains "strobe"
}

# ---------------------------------------------------------------------------
# 4. Successful commands (normal mode — server already running)
# ---------------------------------------------------------------------------
@test "lux color red exits 0" {
    run "${LUX}" color red
    assert_exit 0
}

@test "lux color off exits 0 and uses color command" {
    run "${LUX}" color off
    assert_exit 0
    call_log_contains "^color off"
}

@test "lux color #FF0000 exits 0" {
    run "${LUX}" color "#FF0000"
    assert_exit 0
}

@test "lux color #ff0000 lowercase hex exits 0" {
    run "${LUX}" color "#ff0000"
    assert_exit 0
}

@test "lux off exits 0 and uses off command (not color off)" {
    run "${LUX}" off
    assert_exit 0
    call_log_contains "^off"
}

@test "lux strobe red exits 0" {
    run "${LUX}" strobe red
    assert_exit 0
}

@test "lux strobe red passes --speed to pyluxa4" {
    run "${LUX}" strobe red
    assert_exit 0
    call_log_contains "^strobe red --speed"
}

@test "lux strobe #FF0000 exits 0" {
    run "${LUX}" strobe "#FF0000"
    assert_exit 0
}

@test "lux police exits 0 with pattern police --repeat 0" {
    run "${LUX}" police
    assert_exit 0
    call_log_contains "^pattern police --repeat 0"
}

# ---------------------------------------------------------------------------
# 5. Server lifecycle
# ---------------------------------------------------------------------------
@test "server already running: serve is not called" {
    run "${LUX}" color red
    assert_exit 0
    call_log_not_contains "^serve"
}

@test "server not running: serve is called and command succeeds" {
    export LUX_MOCK_MODE="server_down"
    run "${LUX}" color red
    assert_exit 0
    call_log_contains "^serve"
}

@test "server start timeout: exits 2 after retries" {
    export LUX_MOCK_MODE="server_timeout"
    run "${LUX}" color red
    assert_exit 2
    assert_output_contains "failed to start"
}

@test "server timeout retries exactly SERVER_RETRY_COUNT times" {
    export LUX_MOCK_MODE="server_timeout"
    export LUX_RETRY_COUNT=2
    run "${LUX}" color red
    assert_exit 2
    # api is called once before start, then LUX_RETRY_COUNT times in wait_for_server
    local api_calls
    api_calls=$(grep -c "^api" "${TEST_DIR}/mock_calls.log" 2>/dev/null || echo 0)
    # 1 initial check + 2 retries = 3 total api calls
    [[ "${api_calls}" -eq 3 ]]
}

# ---------------------------------------------------------------------------
# 6. Stop command
# ---------------------------------------------------------------------------
@test "lux stop exits 0 when server is running" {
    run "${LUX}" stop
    assert_exit 0
}

@test "lux stop calls pyluxa4 kill" {
    run "${LUX}" stop
    assert_exit 0
    call_log_contains "^kill"
}

@test "lux stop exits 0 when server is already down" {
    export LUX_MOCK_MODE="server_down"
    run "${LUX}" stop
    assert_exit 0
}

@test "lux stop does not call kill when server is not running" {
    export LUX_MOCK_MODE="server_down"
    run "${LUX}" stop
    assert_exit 0
    call_log_not_contains "^kill"
}

# ---------------------------------------------------------------------------
# 7. Command failures (exit code 3)
# ---------------------------------------------------------------------------
@test "pyluxa4 command failure exits 3" {
    export LUX_MOCK_MODE="cmd_fail"
    run "${LUX}" color red
    assert_exit 3
    assert_output_contains "Command failed"
}

@test "pyluxa4 command failure shows server response" {
    export LUX_MOCK_MODE="cmd_fail"
    run "${LUX}" color red
    assert_exit 3
    assert_output_contains "status"
}

# ---------------------------------------------------------------------------
# 7. Verbose flag
# ---------------------------------------------------------------------------
@test "lux --verbose color red exits 0 and prints response" {
    run "${LUX}" --verbose color red
    assert_exit 0
    assert_output_contains "Response:"
    assert_output_contains "status"
}

@test "lux color red without --verbose does not print response on success" {
    run "${LUX}" color red
    assert_exit 0
    assert_output_not_contains "Response:"
}

@test "lux --verbose with cmd_fail exits 3 and shows full response" {
    export LUX_MOCK_MODE="cmd_fail"
    run "${LUX}" --verbose color red
    assert_exit 3
    assert_output_contains "Command failed"
    assert_output_contains "status"
}

@test "lux --verbose with invalid arg exits 1 (no server call)" {
    run "${LUX}" --verbose color badcolor
    assert_exit 1
    call_log_not_contains "color"
}

# ---------------------------------------------------------------------------
# 8. Infrastructure
# ---------------------------------------------------------------------------
@test "log dir is created if it does not exist" {
    rm -rf "${TEST_DIR}"
    run "${LUX}" color red
    assert_exit 0
    [[ -d "${TEST_DIR}" ]]
}

@test "LUX_PORT override is used in all pyluxa4 calls" {
    export LUX_PORT=19999
    run "${LUX}" color red
    assert_exit 0
    call_log_contains "\-\-port 19999"
}

@test "LUX_RETRY_COUNT=1 timeout fails after single retry" {
    export LUX_MOCK_MODE="server_timeout"
    export LUX_RETRY_COUNT=1
    run "${LUX}" color red
    assert_exit 2
    # 1 initial check + 1 retry = 2 api calls
    local api_calls
    api_calls=$(grep -c "^api" "${TEST_DIR}/mock_calls.log" 2>/dev/null || echo 0)
    [[ "${api_calls}" -eq 2 ]]
}
