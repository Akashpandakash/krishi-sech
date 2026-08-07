#!/usr/bin/env bash

set -euo pipefail

resolve_adb() {
  if command -v adb >/dev/null 2>&1; then
    command -v adb
    return
  fi
  if [[ -n "${ANDROID_SDK_ROOT:-}" && -x "${ANDROID_SDK_ROOT}/platform-tools/adb" ]]; then
    printf '%s\n' "${ANDROID_SDK_ROOT}/platform-tools/adb"
    return
  fi
  if [[ -n "${ANDROID_HOME:-}" && -x "${ANDROID_HOME}/platform-tools/adb" ]]; then
    printf '%s\n' "${ANDROID_HOME}/platform-tools/adb"
    return
  fi
  if [[ -x "${HOME}/Library/Android/sdk/platform-tools/adb" ]]; then
    printf '%s\n' "${HOME}/Library/Android/sdk/platform-tools/adb"
    return
  fi
  printf 'adb was not found. Add Android SDK platform-tools to PATH.\n' >&2
  exit 1
}

adb_bin="$(resolve_adb)"
device_id="${1:-}"

if [[ -z "${device_id}" ]]; then
  device_ids="$("${adb_bin}" devices | awk '$2 == "device" && $1 !~ /^emulator-/ { print $1 }')"
  device_count="$(printf '%s\n' "${device_ids}" | awk 'NF { count++ } END { print count + 0 }')"
  if [[ "${device_count}" -ne 1 ]]; then
    printf 'Expected exactly one USB Android device; found %s. Pass its ID as the first argument.\n' "${device_count}" >&2
    "${adb_bin}" devices -l >&2
    exit 1
  fi
  device_id="${device_ids}"
fi

"${adb_bin}" -s "${device_id}" get-state >/dev/null
"${adb_bin}" -s "${device_id}" reverse tcp:3000 tcp:3000 >/dev/null

if ! "${adb_bin}" -s "${device_id}" reverse --list | awk '$2 == "tcp:3000" && $3 == "tcp:3000" { found=1 } END { exit !found }'; then
  printf 'Failed to verify adb reverse tcp:3000 tcp:3000 for %s.\n' "${device_id}" >&2
  exit 1
fi

printf 'ADB reverse ready: %s tcp:3000 -> host tcp:3000\n' "${device_id}"
printf 'Flutter API base URL: http://127.0.0.1:3000\n'

exec flutter run \
  -d "${device_id}" \
  --dart-define-from-file=config/development.json \
  --dart-define=API_BASE_URL=http://127.0.0.1:3000 \
  --dart-define=APP_ENV=development \
  --dart-define=DEMO_LOGIN_ENABLED=true \
  --dart-define=DEBUG_OTP_ENABLED=true
