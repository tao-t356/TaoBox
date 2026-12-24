#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MENU_SCRIPT="${ROOT_DIR}/ssh-key-menu.sh"
BOOTSTRAP_SCRIPT="${ROOT_DIR}/bootstrap-vps.sh"
SHORT_LAUNCHER="${ROOT_DIR}/f"
UNINSTALL_SCRIPT="${ROOT_DIR}/scripts/uninstall-taobox.sh"
SPEED_SCRIPT="${ROOT_DIR}/scripts/taobox-speed.sh"

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

assert_eq() {
  local expected="$1"
  local actual="$2"
  local label="$3"
  if [ "${expected}" != "${actual}" ]; then
    fail "${label}: expected '${expected}', got '${actual}'"
  fi
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  local label="$3"
  if ! printf '%s' "${haystack}" | grep -Fq -- "${needle}"; then
    fail "${label}: missing '${needle}'"
  fi
}

assert_not_contains() {
  local haystack="$1"
  local needle="$2"
  local label="$3"
  if printf '%s' "${haystack}" | grep -Fqi -- "${needle}"; then
    fail "${label}: unexpectedly found '${needle}'"
  fi
}

echo "[1/6] Syntax checks..."
bash -n "${MENU_SCRIPT}"
bash -n "${BOOTSTRAP_SCRIPT}"
bash -n "${SHORT_LAUNCHER}"
bash -n "${UNINSTALL_SCRIPT}"
bash -n "${SPEED_SCRIPT}"

echo "[2/6] Verify Komari and jshook have been completely removed..."
if grep -qi 'komari' "${MENU_SCRIPT}" "${BOOTSTRAP_SCRIPT}"; then
  fail "Found unexpected Komari references in menu/bootstrap scripts"
fi
if grep -qi 'jshook' "${MENU_SCRIPT}" "${BOOTSTRAP_SCRIPT}" "${SHORT_LAUNCHER}" "${SPEED_SCRIPT}"; then
  fail "Found unexpected jshook references in core scripts"
fi

echo "[3/6] Library load and menu rendering smoke tests..."
menu_output="$(
  TAOBOX_LIB_ONLY=1 bash -c '
    set -euo pipefail
    source "$1"
    print_toolbox_menu
  ' _ "${MENU_SCRIPT}"
)"
assert_contains "${menu_output}" "TaoBox | VPS Toolbox | v0.17.1" "banner version"
assert_contains "${menu_output}" "多协议脚本（sing-box · 全架构）" "menu item 2"
assert_contains "${menu_output}" "网络工具 / BBR / 防火墙" "menu item 5"
assert_contains "${menu_output}" "系统工具 / 清理 / DD" "menu item 6"
assert_not_contains "${menu_output}" "Komari" "main menu has no Komari"

echo "[4/6] Validation & helper unit tests..."
TAOBOX_LIB_ONLY=1 bash -c '
  set -euo pipefail
  source "$1"

  # Port validator
  is_valid_port 1
  is_valid_port 443
  is_valid_port 65535
  ! is_valid_port 0
  ! is_valid_port 65536
  ! is_valid_port "abc"
  ! is_valid_port ""

  # Realm helpers
  is_valid_realm_rule_name "hk-01_test.node"
  ! is_valid_realm_rule_name "bad name"
  is_valid_realm_listen_host "0.0.0.0"
  is_valid_realm_listen_host "::"
  [ "$(format_realm_address "::" "443")" = "[::]:443" ]
  [ "$(format_realm_address "1.2.3.4" "8443")" = "1.2.3.4:8443" ]

  # Auto shutdown date helpers
  [ "$(auto_shutdown_normalize_expiry "2026-09-30 23:59")" = "2026-09-30 23:59:00" ]
  ! auto_shutdown_normalize_expiry "2026-02-30 12:00"
  [ "$(auto_shutdown_add_month_expiry "2026-01-31 12:00:00")" = "2026-02-28 12:00:00" ]
' _ "${MENU_SCRIPT}"

echo "[5/6] Bootstrap install (direct & piped) & uninstall roundtrip test in temp HOME..."
tmp_home="$(mktemp -d)"
trap 'rm -rf "${tmp_home}"' EXIT
HOME="${tmp_home}" bash "${BOOTSTRAP_SCRIPT}" --no-run --target "${tmp_home}/ssh-key-menu.sh" --shortcut taobox_test_f >/dev/null
[ -x "${tmp_home}/ssh-key-menu.sh" ] || fail "bootstrap did not install executable ssh-key-menu.sh"
[ -x "${tmp_home}/.local/bin/taobox_test_f" ] || fail "bootstrap did not install shortcut in ~/.local/bin"

HOME="${tmp_home}" bash "${UNINSTALL_SCRIPT}" --target "${tmp_home}/ssh-key-menu.sh" --shortcut taobox_test_f --yes >/dev/null
[ ! -e "${tmp_home}/ssh-key-menu.sh" ] || fail "uninstall did not remove ssh-key-menu.sh"
[ ! -e "${tmp_home}/.local/bin/taobox_test_f" ] || fail "uninstall did not remove shortcut"

# Verify piped execution (`curl ... | bash`) works cleanly
HOME="${tmp_home}" bash -s -- --no-run --target "${tmp_home}/ssh-key-menu.sh" --shortcut taobox_test_f < "${BOOTSTRAP_SCRIPT}" >/dev/null
[ -x "${tmp_home}/ssh-key-menu.sh" ] || fail "piped bootstrap did not install executable ssh-key-menu.sh"
[ -x "${tmp_home}/.local/bin/taobox_test_f" ] || fail "piped bootstrap did not install shortcut"
HOME="${tmp_home}" bash "${UNINSTALL_SCRIPT}" --target "${tmp_home}/ssh-key-menu.sh" --shortcut taobox_test_f --yes >/dev/null

echo "[6/6] Interactive exit test (choice 0)..."
exit_out="$(printf '0\n' | bash "${MENU_SCRIPT}")"
assert_contains "${exit_out}" "主菜单" "interactive main loop renders menu and exits cleanly on 0"

echo "ALL TESTS PASSED."
