#!/usr/bin/env bats
# Integration tests — require a real Luxafor device and pyluxa4 installed.
# These are NOT run in CI. Run manually:
#   bats tests/lux_integration.bats
#
# Prerequisites:
#   brew install hidapi && pip install pyluxa4
#   Luxafor device plugged in
#   AirPlay Receiver disabled (System Settings → General → AirPlay & Handoff)

REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
LUX="${REPO_ROOT}/lux"

setup() {
    export LUX_LOG_DIR="${HOME}/.lux"
    export LUX_PORT=5001
    export LUX_TOKEN=batsignal
    export LUX_RETRY_COUNT=3
    export LUX_RETRY_SLEEP=2
    unset PYLUXA4_CMD
    unset LUX_MOCK_MODE
}

# ---------------------------------------------------------------------------
# Server lifecycle
# ---------------------------------------------------------------------------
@test "[integration] server starts automatically if not running" {
    # Kill any existing server first
    python3 -m pyluxa4 kill --token "${LUX_TOKEN}" --port "${LUX_PORT}" 2>/dev/null || true
    sleep 1

    run "${LUX}" color green
    [ "${status}" -eq 0 ]

    # Verify server is now running
    local api_output
    api_output=$(python3 -m pyluxa4 api --port "${LUX_PORT}" 2>&1)
    echo "${api_output}" | grep -q "'status': 'success'"
}

@test "[integration] server does not double-start if already running" {
    # Ensure server is running
    run "${LUX}" color green
    [ "${status}" -eq 0 ]

    local pid_before
    pid_before=$(cat "${LUX_LOG_DIR}/server.pid" 2>/dev/null || echo "")

    # Run again — should reuse the existing server
    run "${LUX}" color blue
    [ "${status}" -eq 0 ]

    local pid_after
    pid_after=$(cat "${LUX_LOG_DIR}/server.pid" 2>/dev/null || echo "")

    # PID file should be unchanged (serve was not called again)
    [ "${pid_before}" = "${pid_after}" ]
}

@test "[integration] server log file is created" {
    run "${LUX}" color red
    [ "${status}" -eq 0 ]
    [ -f "${LUX_LOG_DIR}/server.log" ]
}

@test "[integration] server PID file is created and PID is a running process" {
    run "${LUX}" color red
    [ "${status}" -eq 0 ]
    [ -f "${LUX_LOG_DIR}/server.pid" ]

    local pid
    pid=$(cat "${LUX_LOG_DIR}/server.pid")
    # Verify the process is alive
    kill -0 "${pid}" 2>/dev/null
}

# ---------------------------------------------------------------------------
# Commands (visual — confirm with your eyes)
# ---------------------------------------------------------------------------
@test "[integration] lux color red sets light to red" {
    run "${LUX}" color red
    [ "${status}" -eq 0 ]
}

@test "[integration] lux color green sets light to green" {
    run "${LUX}" color green
    [ "${status}" -eq 0 ]
}

@test "[integration] lux color blue sets light to blue" {
    run "${LUX}" color blue
    [ "${status}" -eq 0 ]
}

@test "[integration] lux color #FF8000 sets a custom orange" {
    run "${LUX}" color "#FF8000"
    [ "${status}" -eq 0 ]
}

@test "[integration] lux off turns the light off" {
    run "${LUX}" color red
    [ "${status}" -eq 0 ]
    run "${LUX}" off
    [ "${status}" -eq 0 ]
}

@test "[integration] lux color off turns the light off via color command" {
    run "${LUX}" color red
    [ "${status}" -eq 0 ]
    run "${LUX}" color off
    [ "${status}" -eq 0 ]
}

@test "[integration] lux strobe red strobes the light" {
    run "${LUX}" strobe red
    [ "${status}" -eq 0 ]
    sleep 2
    run "${LUX}" off
    [ "${status}" -eq 0 ]
}

@test "[integration] lux police runs the police pattern" {
    run "${LUX}" police
    [ "${status}" -eq 0 ]
    sleep 2
    run "${LUX}" off
    [ "${status}" -eq 0 ]
}

# ---------------------------------------------------------------------------
# Error handling against a real server
# ---------------------------------------------------------------------------
@test "[integration] invalid token returns exit 3" {
    # Ensure server is running with the correct token first
    run "${LUX}" color green
    [ "${status}" -eq 0 ]

    # Now try with a bad token — should fail with command error
    LUX_TOKEN=wrongtoken run "${LUX}" color red
    [ "${status}" -eq 3 ]
}
