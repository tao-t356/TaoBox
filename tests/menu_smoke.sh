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

echo "[1/7] Syntax checks..."
bash -n "${MENU_SCRIPT}"
bash -n "${BOOTSTRAP_SCRIPT}"
bash -n "${SHORT_LAUNCHER}"
bash -n "${UNINSTALL_SCRIPT}"
bash -n "${SPEED_SCRIPT}"

echo "[2/7] Verify Komari and jshook have been completely removed..."
if grep -qi 'komari' "${MENU_SCRIPT}" "${BOOTSTRAP_SCRIPT}"; then
  fail "Found unexpected Komari references in menu/bootstrap scripts"
fi
if grep -qi 'jshook' "${MENU_SCRIPT}" "${BOOTSTRAP_SCRIPT}" "${SHORT_LAUNCHER}" "${SPEED_SCRIPT}"; then
  fail "Found unexpected jshook references in core scripts"
fi

echo "[3/7] Library load and menu rendering smoke tests..."
menu_output="$(
  TAOBOX_LIB_ONLY=1 bash -c '
    set -euo pipefail
    source "$1"
    print_toolbox_menu
  ' _ "${MENU_SCRIPT}"
)"
assert_contains "${menu_output}" "TaoBox | VPS Toolbox | v0.18.0" "banner version"
assert_contains "${menu_output}" "多协议脚本（sing-box · 全架构）" "menu item 2"
assert_contains "${menu_output}" "网络工具 / BBR / 防火墙" "menu item 5"
assert_contains "${menu_output}" "系统工具 / 清理 / DD" "menu item 6"
assert_not_contains "${menu_output}" "Komari" "main menu has no Komari"

ssh_menu_output="$(
  TAOBOX_LIB_ONLY=1 bash -c '
    set -euo pipefail
    source "$1"
    print_ssh_menu
  ' _ "${MENU_SCRIPT}"
)"
assert_contains "${ssh_menu_output}" "SSH 登录 Telegram 通知" "ssh submenu item 10"
assert_contains "${ssh_menu_output}" "TG 通知" "ssh submenu tg status line"

echo "[4/7] Validation & helper unit tests..."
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

  # SSH Telegram notification helpers
  ssh_tg_is_valid_token "123456789:AAFakeTokenExample_1234567890abcd"
  ! ssh_tg_is_valid_token "not-a-token"
  ssh_tg_is_valid_chat_id "123456789"
  ssh_tg_is_valid_chat_id "-1001234567890"
  ! ssh_tg_is_valid_chat_id "abc123"
  [ "$(ssh_tg_mask_token "123456789:AAFakeTokenExample_1234567890abcd")" = "123456789:****...abcd" ]
  [ "$(ssh_tg_parse_cooldown_seconds "30m")" = "1800" ]
  [ "$(ssh_tg_parse_cooldown_seconds "1h")" = "3600" ]
  [ "$(ssh_tg_parse_cooldown_seconds "45s")" = "45" ]
  [ "$(ssh_tg_parse_cooldown_seconds "0")" = "0" ]
  ! ssh_tg_parse_cooldown_seconds "bad"
  [ "$(ssh_tg_html_escape "a < b & c > d")" = "a &lt; b &amp; c &gt; d" ]

  sample_updates="{\"ok\":true,\"result\":[{\"update_id\":1,\"message\":{\"chat\":{\"id\":10001,\"first_name\":\"Alice\",\"username\":\"alice_ops\",\"type\":\"private\"}}},{\"update_id\":2,\"message\":{\"chat\":{\"id\":-100998877,\"title\":\"Ops Alerts\",\"type\":\"supergroup\"}}}]}"
  parsed_chats="$(ssh_tg_parse_getupdates_chats "${sample_updates}")"
  printf "%s" "${parsed_chats}" | grep -Fq "10001"
  printf "%s" "${parsed_chats}" | grep -Fq -- "-100998877"
' _ "${MENU_SCRIPT}"

echo "[5/7] SSH Telegram PAM hook, cooldown & last-login end-to-end simulation..."
tmp_tg="$(mktemp -d)"
mkdir -p "${tmp_tg}/mockbin" "${tmp_tg}/etc"
cat > "${tmp_tg}/etc/sshd.pam" <<'EOF'
# Mock PAM sshd config
@include common-auth
session optional pam_motd.so
EOF

cat > "${tmp_tg}/mockbin/curl" <<'EOF'
#!/usr/bin/env bash
printf '%s' "$*" | tr '\n' ' ' >> "${MOCK_CURL_LOG}"
printf '\n' >> "${MOCK_CURL_LOG}"
printf '{"ok":true,"result":{"message_id":42}}\n'
EOF
chmod +x "${tmp_tg}/mockbin/curl"

MOCK_CURL_LOG="${tmp_tg}/curl.log" \
PATH="${tmp_tg}/mockbin:${PATH}" \
SSH_TG_CONF_DIR="${tmp_tg}/conf" \
SSH_TG_CONF_FILE="${tmp_tg}/conf/config.env" \
SSH_TG_BIN_DIR="${tmp_tg}/bin" \
SSH_TG_HOOK_SCRIPT="${tmp_tg}/bin/hook.sh" \
SSH_TG_SEND_SCRIPT="${tmp_tg}/bin/send.sh" \
SSH_TG_STATE_DIR="${tmp_tg}/state" \
SSH_TG_LOG_FILE="${tmp_tg}/ssh-tg.log" \
SSH_TG_PAM_FILE="${tmp_tg}/etc/sshd.pam" \
TAOBOX_LIB_ONLY=1 bash -c '
  set -euo pipefail
  source "$1"

  ssh_tg_write_config "1" "123456789:AAFakeTokenExample_1234567890abcd" "999888777" "" "hk-edge-01" "203.0.113.10" "1800" "0" "0" "198.51.100.99" "ci-bot" "https://api.telegram.org"
  ssh_tg_install_scripts
  bash -n "${SSH_TG_HOOK_SCRIPT}"
  bash -n "${SSH_TG_SEND_SCRIPT}"

  # PAM hook enable & disable verification
  ssh_tg_enable_pam_hook
  ssh_tg_pam_is_enabled
  grep -Fq "session optional pam_exec.so ${SSH_TG_HOOK_SCRIPT}" "${SSH_TG_PAM_FILE}"

  # 1st login from IP A at T=1000 -> should send with "首次记录"
  TAOBOX_SSH_TG_SYNC=1 TAOBOX_SSH_TG_NOW_EPOCH=1000 TAOBOX_SSH_TG_NOW_STR="2026-04-01 10:00:00 UTC" \
    PAM_TYPE=open_session PAM_SERVICE=sshd PAM_USER=root PAM_RHOST=198.51.100.10 PAM_TTY=pts/0 \
    "${SSH_TG_HOOK_SCRIPT}"
  [ "$(wc -l < "${MOCK_CURL_LOG}")" -eq 1 ]
  grep -Fq "首次记录" "${MOCK_CURL_LOG}"
  grep -Fq "198.51.100.10" "${MOCK_CURL_LOG}"

  # 2nd login from SAME IP A at T=1500 (within 1800s cooldown) -> suppressed
  TAOBOX_SSH_TG_SYNC=1 TAOBOX_SSH_TG_NOW_EPOCH=1500 TAOBOX_SSH_TG_NOW_STR="2026-04-01 10:08:20 UTC" \
    PAM_TYPE=open_session PAM_SERVICE=sshd PAM_USER=root PAM_RHOST=198.51.100.10 PAM_TTY=pts/1 \
    "${SSH_TG_HOOK_SCRIPT}"
  [ "$(wc -l < "${MOCK_CURL_LOG}")" -eq 1 ]
  grep -Fq "[SKIP cooldown]" "${SSH_TG_LOG_FILE}"

  # 3rd login from DIFFERENT IP B at T=1600 -> sent & includes previous login time and IP A
  TAOBOX_SSH_TG_SYNC=1 TAOBOX_SSH_TG_NOW_EPOCH=1600 TAOBOX_SSH_TG_NOW_STR="2026-04-01 10:10:00 UTC" \
    PAM_TYPE=open_session PAM_SERVICE=sshd PAM_USER=ops PAM_RHOST=198.51.100.20 PAM_TTY=pts/2 \
    "${SSH_TG_HOOK_SCRIPT}"
  [ "$(wc -l < "${MOCK_CURL_LOG}")" -eq 2 ]
  tail -n 1 "${MOCK_CURL_LOG}" | grep -Fq "2026-04-01 10:08:20 UTC"
  tail -n 1 "${MOCK_CURL_LOG}" | grep -Fq "198.51.100.10"

  # 4th login from whitelisted IP -> skipped
  TAOBOX_SSH_TG_SYNC=1 TAOBOX_SSH_TG_NOW_EPOCH=4000 TAOBOX_SSH_TG_NOW_STR="2026-04-01 10:50:00 UTC" \
    PAM_TYPE=open_session PAM_SERVICE=sshd PAM_USER=root PAM_RHOST=198.51.100.99 PAM_TTY=pts/3 \
    "${SSH_TG_HOOK_SCRIPT}"
  [ "$(wc -l < "${MOCK_CURL_LOG}")" -eq 2 ]
  grep -Fq "[SKIP whitelist-ip]" "${SSH_TG_LOG_FILE}"

  # 5th login from IP A after 1800s cooldown elapsed (T=3000) -> sent & shows IP B as previous login
  TAOBOX_SSH_TG_SYNC=1 TAOBOX_SSH_TG_NOW_EPOCH=3000 TAOBOX_SSH_TG_NOW_STR="2026-04-01 10:33:20 UTC" \
    PAM_TYPE=open_session PAM_SERVICE=sshd PAM_USER=root PAM_RHOST=198.51.100.10 PAM_TTY=pts/4 \
    "${SSH_TG_HOOK_SCRIPT}"
  [ "$(wc -l < "${MOCK_CURL_LOG}")" -eq 3 ]
  tail -n 1 "${MOCK_CURL_LOG}" | grep -Fq "198.51.100.20"

  # PAM hook disable leaves original file clean
  ssh_tg_disable_pam_hook
  ! ssh_tg_pam_is_enabled
  grep -Fq "session optional pam_motd.so" "${SSH_TG_PAM_FILE}"
' _ "${MENU_SCRIPT}"
rm -rf "${tmp_tg}"

echo "[6/7] Bootstrap install (direct & piped) & uninstall roundtrip test in temp HOME..."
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

echo "[7/7] Interactive exit test (choice 0)..."
exit_out="$(printf '0\n' | bash "${MENU_SCRIPT}")"
assert_contains "${exit_out}" "主菜单" "interactive main loop renders menu and exits cleanly on 0"

echo "ALL TESTS PASSED."
