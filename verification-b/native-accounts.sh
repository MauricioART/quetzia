#!/usr/bin/env bash
set -euo pipefail
umask 077

account="quetzia-synthetic-$(id -u)"
service=quetzia-fixture
value=synthetic-fixture
scratch=$(mktemp -d)
trap 'rm -f "$scratch"/fixture.keychain-db "$scratch"/fixture.keychain; rmdir "$scratch" 2>/dev/null || true' EXIT
chmod 711 "$scratch"
[[ "$(sudo -n -u nobody id -u)" != "$(id -u)" ]]

case "$1" in
  macos)
    keychain="$scratch/fixture.keychain-db"
    security create-keychain -p synthetic-fixture-password "$keychain"
    security unlock-keychain -p synthetic-fixture-password "$keychain"
    security add-generic-password -a "$account" -s "$service" -w "$value" -T /usr/bin/security "$keychain"
    [[ "$(security find-generic-password -a "$account" -s "$service" -w "$keychain")" == "$value" ]]
    if sudo -n -u nobody /usr/bin/security find-generic-password -a "$account" -s "$service" -w "$keychain" >/dev/null 2>&1; then
      echo "FAIL keychain readable as a distinct OS account"
      exit 1
    fi
    echo "PASS native keychain: owner read and distinct Unix account denied"
    security delete-generic-password -a "$account" -s "$service" "$keychain"
    if security find-generic-password -a "$account" -s "$service" -w "$keychain" >/dev/null 2>&1; then
      exit 1
    fi
    security delete-keychain "$keychain"
    ;;
  ubuntu)
    export QUETZIA_FIXTURE_ACCOUNT="$account" QUETZIA_FIXTURE_VALUE="$value"
    dbus-run-session -- bash -euo pipefail -c '
      printf "%s" synthetic-fixture-password | gnome-keyring-daemon --unlock --components=secrets >/dev/null
      printf "%s" "$QUETZIA_FIXTURE_VALUE" | timeout 20 secret-tool store --label=quetzia-fixture app quetzia account "$QUETZIA_FIXTURE_ACCOUNT"
      [[ "$(timeout 15 secret-tool lookup app quetzia account "$QUETZIA_FIXTURE_ACCOUNT")" == "$QUETZIA_FIXTURE_VALUE" ]]
      set +e
      sudo -n -u nobody env DBUS_SESSION_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS" timeout 15 secret-tool lookup app quetzia account "$QUETZIA_FIXTURE_ACCOUNT" >/dev/null 2>&1
      status=$?
      set -e
      if [[ "$status" -eq 0 || "$status" -eq 124 || "$status" -eq 125 || "$status" -eq 126 || "$status" -eq 127 ]]; then
        echo "FAIL cross-account result: $status"
        exit 1
      fi
      echo "PASS native Secret Service: owner read and distinct Unix account denied"
      secret-tool clear app quetzia account "$QUETZIA_FIXTURE_ACCOUNT"
      if secret-tool lookup app quetzia account "$QUETZIA_FIXTURE_ACCOUNT" >/dev/null; then exit 1; fi
    '
    ;;
esac
