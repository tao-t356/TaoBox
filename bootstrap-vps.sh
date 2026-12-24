#!/usr/bin/env bash

set -euo pipefail

TARGET_PATH="${TARGET_PATH:-${HOME}/ssh-key-menu.sh}"
RUN_AFTER_INSTALL=1
INSTALL_SHORTCUT=1
SHORTCUT_NAME="${SHORTCUT_NAME:-f}"
MARKER="# Managed by TaoBox bootstrap"

usage() {
  cat <<'EOF'
用法:
  bash bootstrap-vps.sh [--no-run] [--target /root/ssh-key-menu.sh]
                        [--shortcut f] [--no-shortcut]

说明:
  - 这是一个自包含安装器，内部已经包含 TaoBox 脚本
  - 支持直接通过 curl -fsSL ... | bash 管道启动
  - 安装完成后，以后直接输入 f 即可打开 TaoBox
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --no-run)
      RUN_AFTER_INSTALL=0
      shift
      ;;
    --shortcut)
      SHORTCUT_NAME="${2:-}"
      shift 2
      ;;
    --no-shortcut)
      INSTALL_SHORTCUT=0
      shift
      ;;
    --target)
      TARGET_PATH="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "未知参数: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

ensure_local_bin_in_path() {
  local local_bin="${HOME}/.local/bin"
  local bashrc="${HOME}/.bashrc"
  mkdir -p "${local_bin}"

  case ":${PATH}:" in
    *":${local_bin}:"*) return 0 ;;
  esac

  if [ -f "${bashrc}" ] && grep -Fqs "${local_bin}" "${bashrc}"; then
    return 0
  fi

  {
    printf '\n'
    printf '# Added by TaoBox bootstrap\n'
    printf 'export PATH="%s:$PATH"\n' "${local_bin}"
  } >> "${bashrc}"
}

install_shortcut() {
  local shortcut_name="$1"
  local shortcut_path=""
  local shortcut_dir=""

  [ -n "${shortcut_name}" ] || return 0

  if [ "$(id -u)" -eq 0 ] && [ -d /usr/local/bin ] && [ -w /usr/local/bin ]; then
    shortcut_dir="/usr/local/bin"
  else
    shortcut_dir="${HOME}/.local/bin"
    ensure_local_bin_in_path
  fi

  mkdir -p "${shortcut_dir}"
  shortcut_path="${shortcut_dir}/${shortcut_name}"

  if [ -e "${shortcut_path}" ] && ! grep -Fqs "${MARKER}" "${shortcut_path}" 2>/dev/null; then
    echo "检测到已有文件 ${shortcut_path}，为了避免覆盖，已跳过快捷命令安装。" >&2
    echo "你仍然可以手动运行: bash ${TARGET_PATH}" >&2
    return 0
  fi

  cat > "${shortcut_path}" <<EOF
#!/usr/bin/env bash
${MARKER}
exec bash "${TARGET_PATH}" "\$@"
EOF
  chmod +x "${shortcut_path}"
  echo "已安装快捷命令: ${shortcut_name}"
  echo "快捷命令路径: ${shortcut_path}"
}

write_menu_script() {
  local target_dir=""
  target_dir="$(dirname "${TARGET_PATH}")"
  mkdir -p "${target_dir}"
  cat > "${TARGET_PATH}" <<'MENU'
#!/usr/bin/env bash

set -euo pipefail

SCRIPT_NAME="$(basename "$0")"
SCRIPT_PATH="$(cd "$(dirname "$0")" >/dev/null 2>&1 && pwd)/$(basename "$0")"
APP_NAME="TaoBox"
REPO_SLUG="tao-t356/TaoBox"
TOOLBOX_VERSION="0.18.0"
CURRENT_USER="$(id -un)"
CURRENT_HOME="${HOME:-/root}"
SSH_DIR="${CURRENT_HOME}/.ssh"
AUTHORIZED_KEYS="${SSH_DIR}/authorized_keys"
MARK_BEGIN="# BEGIN VPS-SSH-KEY-MENU"
MARK_END="# END VPS-SSH-KEY-MENU"
SSH_TG_CONF_DIR="${SSH_TG_CONF_DIR:-/etc/taobox-ssh-tg}"
SSH_TG_CONF_FILE="${SSH_TG_CONF_FILE:-${SSH_TG_CONF_DIR}/config.env}"
SSH_TG_BIN_DIR="${SSH_TG_BIN_DIR:-/usr/local/libexec/taobox-ssh-tg}"
SSH_TG_HOOK_SCRIPT="${SSH_TG_HOOK_SCRIPT:-${SSH_TG_BIN_DIR}/hook.sh}"
SSH_TG_SEND_SCRIPT="${SSH_TG_SEND_SCRIPT:-${SSH_TG_BIN_DIR}/send.sh}"
SSH_TG_STATE_DIR="${SSH_TG_STATE_DIR:-/var/lib/taobox-ssh-tg}"
SSH_TG_LOG_FILE="${SSH_TG_LOG_FILE:-/var/log/taobox-ssh-tg.log}"
SSH_TG_PAM_FILE="${SSH_TG_PAM_FILE:-/etc/pam.d/sshd}"
SSH_TG_PAM_BEGIN="# BEGIN TAOBOX-SSH-TG"
SSH_TG_PAM_END="# END TAOBOX-SSH-TG"
SSH_TG_DEFAULT_COOLDOWN=1800
SSH_TG_DEFAULT_API_BASE="https://api.telegram.org"
REALM_BIN="/usr/local/bin/realm"
REALM_DIR="/etc/realm"
REALM_RULES_FILE="${REALM_DIR}/taobox-rules.tsv"
REALM_CONFIG="${REALM_DIR}/config.toml"
REALM_SERVICE="/etc/systemd/system/realm.service"
NPM_DIR="/opt/npm"
NPM_COMPOSE_FILE="${NPM_DIR}/docker-compose.yml"
AUTO_SHUTDOWN_DIR="/etc/taobox-auto-shutdown"
AUTO_SHUTDOWN_EXPIRY_FILE="${AUTO_SHUTDOWN_DIR}/expiry"
AUTO_SHUTDOWN_SERVICE_UNIT="taobox-auto-shutdown.service"
AUTO_SHUTDOWN_TIMER_UNIT="taobox-auto-shutdown.timer"
AUTO_SHUTDOWN_SERVICE_FILE="/etc/systemd/system/${AUTO_SHUTDOWN_SERVICE_UNIT}"
AUTO_SHUTDOWN_TIMER_FILE="/etc/systemd/system/${AUTO_SHUTDOWN_TIMER_UNIT}"

C_CYAN=""
C_GREEN=""
C_YELLOW=""
C_RED=""
C_BOLD=""
C_RESET=""
if command -v tput >/dev/null 2>&1 && [ -n "${TERM:-}" ] && [ "${TERM}" != "dumb" ]; then
  C_CYAN="$(tput setaf 6 2>/dev/null || true)"
  C_GREEN="$(tput setaf 2 2>/dev/null || true)"
  C_YELLOW="$(tput setaf 3 2>/dev/null || true)"
  C_RED="$(tput setaf 1 2>/dev/null || true)"
  C_BOLD="$(tput bold 2>/dev/null || true)"
  C_RESET="$(tput sgr0 2>/dev/null || true)"
fi

say() { printf '%s\n' "$*"; }
ok() { printf '%s%s%s\n' "${C_GREEN}" "$*" "${C_RESET}"; }
warn() { printf '%s%s%s\n' "${C_YELLOW}" "$*" "${C_RESET}"; }
err() { printf '%s%s%s\n' "${C_RED}" "$*" "${C_RESET}" >&2; }
have_cmd() { command -v "$1" >/dev/null 2>&1; }

repeat_char() {
  local char="$1"
  local count="$2"
  local out=""
  while [ "${count}" -gt 0 ]; do
    out="${out}${char}"
    count=$((count - 1))
  done
  printf '%s' "${out}"
}

get_primary_ip() {
  local ip=""
  if have_cmd hostname; then
    ip="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
  fi
  if [ -z "${ip}" ] && have_cmd ip; then
    ip="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if ($i=="src") {print $(i+1); exit}}' || true)"
  fi
  if [ -z "${ip}" ] && have_cmd ip; then
    ip="$(ip -6 route get 2606:4700:4700::1111 2>/dev/null | awk '{for(i=1;i<=NF;i++) if ($i=="src") {print $(i+1); exit}}' || true)"
  fi
  printf '%s' "${ip}"
}

get_os_pretty_name() {
  if [ -r /etc/os-release ]; then
    (
      . /etc/os-release
      printf '%s' "${PRETTY_NAME:-Linux}"
    )
  else
    uname -s
  fi
}

get_os_id() {
  if [ -r /etc/os-release ]; then
    (
      . /etc/os-release
      printf '%s' "${ID:-}"
    )
  fi
}

get_realm_summary() {
  local enabled_count=0
  if [ ! -x "${REALM_BIN}" ]; then
    printf 'not-installed'
    return 0
  fi
  enabled_count="$(realm_enabled_rule_count)"
  if have_cmd systemctl && systemctl is-active --quiet realm 2>/dev/null; then
    printf 'active(%s)' "${enabled_count}"
  else
    printf 'stopped(%s)' "${enabled_count}"
  fi
}

get_auto_shutdown_summary() {
  local expiry=""
  expiry="$(auto_shutdown_read_expiry)"
  if [ -z "${expiry}" ]; then
    printf '未设置'
  else
    printf '%s' "${expiry}"
  fi
}

get_firewall_summary() {
  local backend=""
  backend="$(detect_firewall_backend)"
  case "${backend}" in
    ufw)
      if ufw status 2>/dev/null | grep -q 'Status: active'; then
        printf 'ufw(active)'
      else
        printf 'ufw(inactive)'
      fi
      ;;
    firewalld)
      printf 'firewalld(active)'
      ;;
    *)
      printf '未启用'
      ;;
  esac
}

get_singbox_summary() {
  if ! have_cmd sing-box && [ ! -x /usr/local/bin/vless-xhttp-reality-self ]; then
    printf '未安装'
    return 0
  fi
  if have_cmd systemctl && systemctl is-active --quiet sing-box 2>/dev/null; then
    printf '运行中'
  elif [ -x /usr/local/bin/vless-xhttp-reality-self ]; then
    printf '已安装'
  else
    printf '未运行'
  fi
}

get_docker_summary() {
  if ! have_cmd docker; then
    printf 'not-installed'
    return 0
  fi

  if docker info >/dev/null 2>&1 || (have_cmd sudo && sudo docker info >/dev/null 2>&1); then
    printf 'ready'
  else
    printf 'installed'
  fi
}

get_xanmod_summary() {
  if uname -r 2>/dev/null | grep -qi xanmod; then
    printf 'xanmod'
  else
    printf 'stock'
  fi
}

get_bbr_summary() {
  if have_cmd sysctl; then
    sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || printf 'unknown'
  else
    printf 'unknown'
  fi
}

print_divider() {
  say "------------------------------------------------------------"
}

print_section_title() {
  local title="$1"
  printf '%s%s%s\n' "${C_BOLD}" "${title}" "${C_RESET}"
}

menu_item() {
  local key="$1"
  local label="$2"
  printf '  %-3s %s\n' "${key}." "${label}"
}

menu_back_item() {
  printf '  %-3s %s\n' "0." "返回上一级"
}

menu_exit_item() {
  printf '  %-3s %s\n' "0." "退出"
}

print_logo() {
  local primary_ip=""
  local kernel=""
  local arch=""
  local os_name=""
  local uptime_text=""
  local border=""
  local title_line=""
  local line=""
  local docker_state=""
  local kernel_state=""
  local bbr_state=""
  local realm_state=""

  primary_ip="$(get_primary_ip)"
  kernel="$(uname -r 2>/dev/null || printf 'unknown')"
  arch="$(uname -m 2>/dev/null || printf 'unknown')"
  os_name="$(get_os_pretty_name)"
  uptime_text="$(uptime -p 2>/dev/null || uptime 2>/dev/null || printf 'unknown')"
  docker_state="$(get_docker_summary)"
  kernel_state="$(get_xanmod_summary)"
  bbr_state="$(get_bbr_summary)"
  realm_state="$(get_realm_summary)"
  border="$(repeat_char "═" 62)"
  title_line="${APP_NAME} | VPS Toolbox | v${TOOLBOX_VERSION} (${arch})"

  say "${C_CYAN}╔${border}╗${C_RESET}"
  printf '%s\n' "${C_CYAN}║${C_RESET} ${C_BOLD}$(printf '%-60.60s' "${title_line}")${C_RESET} ${C_CYAN}║${C_RESET}"
  say "${C_CYAN}╠${border}╣${C_RESET}"

  line="Host   : $(hostname)    User   : ${CURRENT_USER}"
  printf '%s\n' "${C_CYAN}║${C_RESET} $(printf '%-60.60s' "${line}") ${C_CYAN}║${C_RESET}"

  line="IP     : ${primary_ip:-unknown}    Kernel : ${kernel}"
  printf '%s\n' "${C_CYAN}║${C_RESET} $(printf '%-60.60s' "${line}") ${C_CYAN}║${C_RESET}"

  line="OS     : ${os_name}"
  printf '%s\n' "${C_CYAN}║${C_RESET} $(printf '%-60.60s' "${line}") ${C_CYAN}║${C_RESET}"

  line="Uptime : ${uptime_text}"
  printf '%s\n' "${C_CYAN}║${C_RESET} $(printf '%-60.60s' "${line}") ${C_CYAN}║${C_RESET}"

  line="Status : docker=${docker_state}  realm=${realm_state}  tcp=${bbr_state}(${kernel_state})"
  printf '%s\n' "${C_CYAN}║${C_RESET} $(printf '%-60.60s' "${line}") ${C_CYAN}║${C_RESET}"

  say "${C_CYAN}╚${border}╝${C_RESET}"
}

run_docker() {
  if ! have_cmd docker; then
    err "当前系统未安装 Docker。"
    return 1
  fi

  if docker info >/dev/null 2>&1; then
    docker "$@"
  elif have_cmd sudo && sudo docker info >/dev/null 2>&1; then
    sudo docker "$@"
  else
    err "当前用户无法访问 Docker，请切换到 root 或加入 docker 组。"
    return 1
  fi
}

has_controlling_tty() {
  [ -r /dev/tty ] && (: </dev/tty) 2>/dev/null
}

prompt_read() {
  if has_controlling_tty; then
    read -r "$@" < /dev/tty || return 1
  else
    read -r "$@" || return 1
  fi
}

prompt_secret() {
  if has_controlling_tty; then
    read -r -s "$@" < /dev/tty || return 1
  else
    read -r -s "$@" || return 1
  fi
}

run_with_tty() {
  if has_controlling_tty && [ -w /dev/tty ] && (: >/dev/tty) 2>/dev/null; then
    "$@" < /dev/tty > /dev/tty 2>&1
  else
    "$@"
  fi
}

pause() { printf '\n'; prompt_read -p "按回车继续..." _ || true; }

require_cmd() {
  if ! have_cmd "$1"; then
    err "缺少命令: $1"
    return 1
  fi
}

ensure_ssh_dir() {
  mkdir -p "${SSH_DIR}"
  chmod 700 "${SSH_DIR}"
  touch "${AUTHORIZED_KEYS}"
  chmod 600 "${AUTHORIZED_KEYS}"
}

count_authorized_keys() {
  if [ -f "${AUTHORIZED_KEYS}" ]; then
    awk 'NF{n++} END{print n+0}' "${AUTHORIZED_KEYS}"
  else
    echo 0
  fi
}

default_editor() {
  if [ -n "${EDITOR:-}" ]; then
    printf '%s' "${EDITOR}"
  elif have_cmd nano; then
    printf 'nano'
  else
    printf 'vi'
  fi
}

sudo_prefix() {
  if [ "$(id -u)" -eq 0 ]; then
    printf ''
  elif have_cmd sudo; then
    printf 'sudo'
  else
    return 1
  fi
}

docker_ready() {
  have_cmd docker || return 1
  docker info >/dev/null 2>&1 || (have_cmd sudo && sudo docker info >/dev/null 2>&1)
}

run_npm_compose() {
  if [ ! -f "${NPM_COMPOSE_FILE}" ]; then
    err "未找到 NPM 配置文件 ${NPM_COMPOSE_FILE}。"
    return 1
  fi

  if docker compose version >/dev/null 2>&1; then
    run_docker compose -f "${NPM_COMPOSE_FILE}" "$@"
  elif have_cmd docker-compose; then
    if [ "$(id -u)" -eq 0 ]; then
      docker-compose -f "${NPM_COMPOSE_FILE}" "$@"
    elif have_cmd sudo; then
      sudo docker-compose -f "${NPM_COMPOSE_FILE}" "$@"
    else
      err "当前用户无法运行 docker-compose。"
      return 1
    fi
  else
    err "未检测到 Docker Compose。"
    return 1
  fi
}

run_root() {
  local root_cmd=""
  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限。"
    return 1
  fi

  if [ -n "${root_cmd}" ]; then
    "${root_cmd}" "$@"
  else
    "$@"
  fi
}

effective_sshd_status() {
  local field="$1"
  local sshd_bin=""
  if have_cmd sshd; then
    sshd_bin="$(command -v sshd)"
  elif [ -x /usr/sbin/sshd ]; then
    sshd_bin="/usr/sbin/sshd"
  fi

  if [ -n "${sshd_bin}" ]; then
    "${sshd_bin}" -T 2>/dev/null | awk -v key="${field}" '$1 == key {print $2; exit}'
    return 0
  fi

  printf 'unknown'
}

password_status_text() {
  local status
  status="$(effective_sshd_status passwordauthentication)"
  case "${status}" in
    yes) printf '已启用' ;;
    no) printf '未启用' ;;
    *) printf '未知' ;;
  esac
}

pubkey_status_text() {
  local status
  status="$(effective_sshd_status pubkeyauthentication)"
  case "${status}" in
    yes) printf '已启用' ;;
    no) printf '未启用' ;;
    *) printf '未知' ;;
  esac
}

print_ssh_menu() {
  clear 2>/dev/null || true
  print_logo
  print_section_title "SSH 登录管理"
  say "  密码登录 : $(password_status_text)"
  say "  公钥登录 : $(pubkey_status_text)"
  say "  公钥条数 : $(count_authorized_keys)"
  say "  TG 通知  : $(get_ssh_tg_summary)"
  print_divider
  menu_item "1" "生成本机密钥对"
  menu_item "2" "手动输入一行公钥"
  menu_item "3" "GitHub 导入已有公钥"
  menu_item "4" "URL 导入已有公钥"
  menu_item "5" "编辑公钥文件"
  menu_item "6" "查看本机密钥"
  menu_item "7" "查看 authorized_keys"
  menu_item "8" "关闭密码登录"
  menu_item "9" "开启密码登录"
  menu_item "10" "SSH 登录 Telegram 通知"
  menu_back_item
  print_divider
}

append_keys_text() {
  local payload="$1"
  local tmp_file

  ensure_ssh_dir

  tmp_file="$(mktemp)"
  {
    [ -f "${AUTHORIZED_KEYS}" ] && cat "${AUTHORIZED_KEYS}"
    printf '%s\n' "${payload}"
  } | awk 'NF && !seen[$0]++' > "${tmp_file}"

  mv "${tmp_file}" "${AUTHORIZED_KEYS}"
  chmod 600 "${AUTHORIZED_KEYS}"
}

validate_public_key_line() {
  case "$1" in
    ssh-*|ecdsa-*|sk-ssh-*|sk-ecdsa-*) return 0 ;;
    *) return 1 ;;
  esac
}

fetch_url_text() {
  local url="$1"

  if have_cmd curl; then
    curl -fsSL "${url}"
  elif have_cmd wget; then
    wget -qO- "${url}"
  else
    err "需要 curl 或 wget 其中一个命令。"
    return 1
  fi
}

option_generate_keypair() {
  require_cmd ssh-keygen || return 1
  ensure_ssh_dir

  local default_path="${SSH_DIR}/id_ed25519"
  local key_path=""
  local comment=""

  prompt_read -p "密钥保存路径 [${default_path}]: " key_path
  key_path="${key_path:-${default_path}}"

  if [ -e "${key_path}" ] || [ -e "${key_path}.pub" ]; then
    prompt_read -p "文件已存在，是否覆盖？[y/N]: " confirm
    case "${confirm}" in
      y|Y) ;;
      *) warn "已取消。"; return 0 ;;
    esac
  fi

  prompt_read -p "注释 [${CURRENT_USER}@$(hostname)]: " comment
  comment="${comment:-${CURRENT_USER}@$(hostname)}"

  run_with_tty ssh-keygen -t ed25519 -f "${key_path}" -C "${comment}"
  ok "已生成密钥：${key_path}"
  [ -f "${key_path}.pub" ] && say "公钥内容：" && cat "${key_path}.pub"
}

option_manual_key() {
  local key_line=""
  prompt_read -p "请粘贴一整行 SSH 公钥: " key_line

  if [ -z "${key_line}" ]; then
    warn "没有输入内容。"
    return 0
  fi

  if ! validate_public_key_line "${key_line}"; then
    err "这看起来不像标准 SSH 公钥。"
    return 1
  fi

  append_keys_text "${key_line}"
  ok "公钥已写入 ${AUTHORIZED_KEYS}"
}

option_import_github() {
  local gh_user=""
  local url=""
  local body=""

  prompt_read -p "GitHub 用户名: " gh_user
  if [ -z "${gh_user}" ]; then
    warn "GitHub 用户名不能为空。"
    return 0
  fi

  url="https://github.com/${gh_user}.keys"
  body="$(fetch_url_text "${url}")" || return 1

  if [ -z "${body}" ]; then
    err "没有拉取到任何公钥，请确认 ${gh_user} 账号下已经上传了公钥。"
    return 1
  fi

  append_keys_text "${body}"
  ok "已从 GitHub 导入公钥。"
}

option_import_url() {
  local url=""
  local body=""

  prompt_read -p "公钥 URL: " url
  if [ -z "${url}" ]; then
    warn "URL 不能为空。"
    return 0
  fi

  body="$(fetch_url_text "${url}")" || return 1

  if [ -z "${body}" ]; then
    err "URL 返回为空。"
    return 1
  fi

  append_keys_text "${body}"
  ok "已从 URL 导入公钥。"
}

option_edit_authorized_keys() {
  ensure_ssh_dir
  local editor
  editor="$(default_editor)"
  run_with_tty "${editor}" "${AUTHORIZED_KEYS}"
}

option_view_local_keys() {
  ensure_ssh_dir
  say "SSH 目录: ${SSH_DIR}"
  say "--------------------------------------------------"
  ls -la "${SSH_DIR}" 2>/dev/null || true
  say "--------------------------------------------------"
  if ls "${SSH_DIR}"/*.pub >/dev/null 2>&1; then
    for pub_file in "${SSH_DIR}"/*.pub; do
      say ">>> ${pub_file}"
      cat "${pub_file}"
      say ""
    done
  else
    warn "当前目录下还没有 .pub 公钥文件。"
  fi
}

option_view_authorized_keys() {
  ensure_ssh_dir
  if [ ! -s "${AUTHORIZED_KEYS}" ]; then
    warn "${AUTHORIZED_KEYS} 还是空的。"
    return 0
  fi

  say "文件: ${AUTHORIZED_KEYS}"
  say "--------------------------------------------------"
  nl -ba "${AUTHORIZED_KEYS}"
}

option_show_system_info() {
  local os_name="unknown"
  local local_ip="unknown"

  os_name="$(get_os_pretty_name)"
  local_ip="$(get_primary_ip)"
  local_ip="${local_ip:-unknown}"

  say "${C_BOLD}${C_CYAN}系统信息总览${C_RESET}"
  print_divider
  say "主机名: $(hostname)"
  say "当前用户: ${CURRENT_USER}"
  say "系统: ${os_name}"
  say "架构: $(uname -m 2>/dev/null || printf 'unknown')"
  say "内核: $(uname -srmo 2>/dev/null || uname -a)"
  say "本机 IP: ${local_ip}"
  say "启动时间: $(uptime -p 2>/dev/null || uptime)"
  say "时间: $(date '+%Y-%m-%d %H:%M:%S %Z')"
  say "防火墙: $(get_firewall_summary)"
  say "到期关机: $(get_auto_shutdown_summary)"
  print_divider

  if have_cmd free; then
    say "[内存]"
    free -h
    print_divider
  fi

  if have_cmd df; then
    say "[磁盘]"
    df -h /
    print_divider
  fi

  if have_cmd ss; then
    say "[监听端口（前 12 行）]"
    ss -tulpn 2>/dev/null | sed -n '1,12p'
  fi
}

run_remote_installer() {
  local project_name="$1"
  local project_url="$2"
  local note="${3:-}"
  local script_arg="${4:-}"
  local preset_domain="${5:-}"
  local tmp_file=""
  local download_url=""
  local fallback_url=""
  local download_tool=""
  local download_ok=0
  local old_taobox_preset_domain="${TAOBOX_PRESET_DOMAIN-}"
  local had_taobox_preset_domain=0

  if [ "$(id -u)" -ne 0 ]; then
    err "${project_name} 建议使用 root 运行。"
    printf '\n'
    prompt_read -p "按回车返回工具箱..." _ || true
    return 0
  fi

  if [ -n "${note}" ]; then
    say "说明: ${note}"
  fi

  download_url="${project_url}"

  case "${project_url}" in
    https://raw.githubusercontent.com/tao-t356/TaoBox/main/scripts/taobox-speed.sh)
      download_url="https://api.github.com/repos/tao-t356/TaoBox/contents/scripts/taobox-speed.sh?ref=main&ts=$(date +%s)"
      ;;
    https://raw.githubusercontent.com/tao-t356/vless-xhttp-reality-self/main/install.sh)
      download_url="https://api.github.com/repos/tao-t356/vless-xhttp-reality-self/contents/install.sh?ref=main&ts=$(date +%s)"
      ;;
    https://raw.githubusercontent.com/tao-t356/Docker-Nginx-Proxy-Manager/main/install.sh)
      download_url="https://api.github.com/repos/tao-t356/Docker-Nginx-Proxy-Manager/contents/install.sh?ref=main&ts=$(date +%s)"
      ;;
  esac

  if [ "${download_url}" != "${project_url}" ]; then
    fallback_url="${project_url}"
    case "${fallback_url}" in
      *\?*) fallback_url="${fallback_url}&ts=$(date +%s)" ;;
      *) fallback_url="${fallback_url}?ts=$(date +%s)" ;;
    esac
  fi

  if ! tmp_file="$(mktemp)"; then
    err "无法创建临时文件。"
    printf '\n'
    prompt_read -p "按回车返回工具箱..." _ || true
    return 0
  fi
  if have_cmd curl; then
    download_tool="curl"
    if printf '%s' "${download_url}" | grep -q '^https://api.github.com/repos/'; then
      if curl -fsSL -H "Accept: application/vnd.github.raw" -H "Cache-Control: no-cache" "${download_url}" -o "${tmp_file}"; then
        download_ok=1
      fi
    else
      if curl -fsSL -H "Cache-Control: no-cache" "${download_url}" -o "${tmp_file}"; then
        download_ok=1
      fi
    fi
  elif have_cmd wget; then
    download_tool="wget"
    if printf '%s' "${download_url}" | grep -q '^https://api.github.com/repos/'; then
      if wget -qO "${tmp_file}" --header="Accept: application/vnd.github.raw" --header="Cache-Control: no-cache" "${download_url}"; then
        download_ok=1
      fi
    else
      if wget -qO "${tmp_file}" --header="Cache-Control: no-cache" "${download_url}"; then
        download_ok=1
      fi
    fi
  else
    err "需要 curl 或 wget 其中一个命令。"
    rm -f "${tmp_file}"
    printf '\n'
    prompt_read -p "按回车返回工具箱..." _ || true
    return 0
  fi

  if [ "${download_ok}" -eq 1 ]; then
    if [ ! -s "${tmp_file}" ] || ! bash -n "${tmp_file}" >/dev/null 2>&1; then
      warn "主下载地址返回的脚本内容无效。"
      download_ok=0
    fi
  fi

  if [ "${download_ok}" -ne 1 ] && [ -n "${fallback_url}" ]; then
    warn "GitHub API 下载失败或内容无效，改用上游 raw 地址重试。"
    download_ok=0
    if [ "${download_tool}" = "curl" ]; then
      if curl -fsSL -H "Cache-Control: no-cache" "${fallback_url}" -o "${tmp_file}"; then
        download_ok=1
      fi
    else
      if wget -qO "${tmp_file}" --header="Cache-Control: no-cache" "${fallback_url}"; then
        download_ok=1
      fi
    fi
    if [ "${download_ok}" -eq 1 ]; then
      if [ ! -s "${tmp_file}" ] || ! bash -n "${tmp_file}" >/dev/null 2>&1; then
        download_ok=0
      fi
    fi
  fi

  if [ "${download_ok}" -ne 1 ]; then
    err "下载到的 ${project_name} 安装脚本不可用，已停止执行。"
    rm -f "${tmp_file}"
    printf '\n'
    prompt_read -p "按回车返回工具箱..." _ || true
    return 0
  fi

  local rc=0
  if [ "${TAOBOX_PRESET_DOMAIN+x}" = "x" ]; then
    had_taobox_preset_domain=1
  fi
  if [ -n "${preset_domain}" ]; then
    export TAOBOX_PRESET_DOMAIN="${preset_domain}"
  fi

  if [ -n "${script_arg}" ]; then
    run_with_tty bash "${tmp_file}" "${script_arg}" || rc=$?
  else
    run_with_tty bash "${tmp_file}" || rc=$?
  fi

  if [ "${had_taobox_preset_domain}" -eq 1 ]; then
    export TAOBOX_PRESET_DOMAIN="${old_taobox_preset_domain}"
  else
    unset TAOBOX_PRESET_DOMAIN
  fi

  if [ "${project_url}" = "https://raw.githubusercontent.com/tao-t356/vless-xhttp-reality-self/main/install.sh" ]; then
    refresh_vless_project_legacy_launcher
  fi

  rm -f "${tmp_file}"
  if [ "${rc}" -ne 0 ]; then
    warn "${project_name} 已退出，返回码: ${rc}"
  fi
  printf '\n'
  prompt_read -p "按回车返回工具箱..." _ || true
  return 0
}

refresh_vless_project_legacy_launcher() {
  local bin_path="/usr/local/bin/vless-xhttp-reality-self"
  local legacy_path="/usr/local/bin/vless-xhttp-reality-self.sh"

  if [ "$(id -u)" -ne 0 ]; then
    return 0
  fi

  [ -x "${bin_path}" ] || return 0
  mkdir -p "$(dirname "${legacy_path}")" 2>/dev/null || return 0

  if cat > "${legacy_path}" <<'EOF'
#!/usr/bin/env bash
exec /usr/local/bin/vless-xhttp-reality-self "$@"
EOF
  then
    chmod 0755 "${legacy_path}" 2>/dev/null || true
    say "已刷新旧命令兼容入口: ${legacy_path}"
  else
    warn "未能刷新旧命令兼容入口: ${legacy_path}"
  fi
}


option_run_bbr_direct_optimize() {
  case "$(get_os_id)" in
    debian|ubuntu) ;;
    *)
      warn "当前系统不是 Debian / Ubuntu，脚本可能不兼容。"
      ;;
  esac

  run_remote_installer \
    "TaoBox Speed · BBR 直连/落地优化" \
    "https://raw.githubusercontent.com/tao-t356/TaoBox/main/scripts/taobox-speed.sh" \
    "对接 Eric86777/vps-tcp-tune 菜单 3：BBR 直连/落地优化（智能带宽检测）。" \
    "--tcp-direct"
}

option_run_vless_project() {
  case "$(get_os_id)" in
    debian|ubuntu) ;;
    *)
      warn "当前系统不是 Debian / Ubuntu，脚本可能不兼容。"
      ;;
  esac

  say "即将启动多协议脚本（sing-box 核心 · 支持 amd64 / arm64 / armv7）。"
  say "- 上游项目: https://github.com/tao-t356/vless-xhttp-reality-self"
  say "- 特性: VLESS+REALITY / Hysteria2 / AnyTLS / SS-2022 / Argo / L2TP / SOCKS5 / SNI 测速"
  say "- TaoBox 每次直连拉取上游最新 install.sh 并保留 TTY 交互，自动跟随上游更新"
  printf '\n'
  run_remote_installer \
    "vless-xhttp-reality-self" \
    "https://raw.githubusercontent.com/tao-t356/vless-xhttp-reality-self/main/install.sh"
}

option_run_npm_docker() {
  run_remote_installer \
    "Docker-Nginx-Proxy-Manager" \
    "https://raw.githubusercontent.com/tao-t356/Docker-Nginx-Proxy-Manager/main/install.sh" \
    "上游菜单可安装或卸载 Docker 与 Nginx Proxy Manager。"
}

option_run_nexttrace() {
  run_remote_installer \
    "NextTrace" \
    "https://nxtrace.org/nt" \
    "它会在线安装 NextTrace。"
}

option_run_nodequality() {
  run_remote_installer \
    "NodeQuality 综合测评" \
    "https://run.NodeQuality.com" \
    "它会运行 NodeQuality 的 VPS 综合测评。"
}

option_run_warp() {
  local warp_url=""
  warp_url="${WARP_INSTALLER_URL:-https://gitlab.com/fscarmen/warp/-/raw/main/menu.sh}"

  case "$(get_os_id)" in
    debian|ubuntu|centos|rhel|fedora|alpine) ;;
    *) warn "当前系统未在 fscarmen 常见支持列表内，脚本可能不兼容。" ;;
  esac

  say "${C_BOLD}${C_CYAN}Cloudflare WARP (fscarmen)${C_RESET}"
  say "--------------------------------------------------"
  say "用途: 补齐双栈 IPv4/IPv6、全局出站、socks5 分流、WARP+"
  say "来源: ${warp_url}"
  say "说明: 将打开 fscarmen WARP 菜单，双栈相关选项在该菜单内选择。"
  say "提示: 若默认 gitlab 源无法访问，可用自定义镜像覆盖："
  say "      export WARP_INSTALLER_URL=<镜像地址> 后重试。"
  say "--------------------------------------------------"

  run_remote_installer \
    "WARP (fscarmen)" \
    "${warp_url}" \
    "它会打开 fscarmen WARP 菜单，可配置双栈 IPv4/IPv6、全局出站、socks5、WARP+。"
}

option_xanmod_info() {
  local level="unknown"
  local package_name="unknown"
  local current_kernel=""
  local current_cc="unknown"
  local current_qdisc="unknown"

  level="$(detect_x86_64_psabi_level 2>/dev/null || printf 'unknown')"
  package_name="$(detect_xanmod_package 2>/dev/null || printf 'unknown')"
  current_kernel="$(uname -r 2>/dev/null || printf 'unknown')"
  if have_cmd sysctl; then
    current_cc="$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || printf 'unknown')"
    current_qdisc="$(sysctl -n net.core.default_qdisc 2>/dev/null || printf 'unknown')"
  fi

  say "${C_BOLD}${C_CYAN}XanMod / BBRv3 状态${C_RESET}"
  say "--------------------------------------------------"
  say "当前内核: ${current_kernel}"
  if printf '%s' "${current_kernel}" | grep -qi xanmod; then
    say "XanMod 状态: 已安装"
  else
    say "XanMod 状态: 未检测到"
  fi
  say "CPU x86-64 psABI level: ${level}"
  say "推荐安装包: ${package_name}"
  say "当前拥塞控制算法: ${current_cc}"
  say "当前默认队列算法: ${current_qdisc}"
  say "说明: XanMod 官方当前标注内置并默认启用 Google's BBRv3 TCP congestion control（名称仍显示为 bbr）"
  say "--------------------------------------------------"
}

option_install_xanmod() {
  local root_cmd=""
  local package_name=""
  local codename=""
  local tmp_script=""

  if [ "$(uname -m 2>/dev/null)" != "x86_64" ]; then
    err "当前只为 x86_64 设计了 XanMod 安装流程。"
    return 1
  fi

  case "$(get_os_id)" in
    debian|ubuntu) ;;
    *)
      err "XanMod 安装流程当前只支持 Debian / Ubuntu。"
      return 1
      ;;
  esac

  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能安装 XanMod。"
    return 1
  fi

  package_name="$(detect_xanmod_package 2>/dev/null || true)"
  codename="$(get_linux_codename 2>/dev/null || true)"
  if [ -z "${package_name}" ]; then
    err "无法识别 CPU 等级，已停止。"
    return 1
  fi

  if [ -z "${codename}" ]; then
    err "无法识别系统发行版代号（codename），已停止安装。"
    return 1
  fi

  say "即将安装 XanMod 内核。"
  say "系统代号: ${codename:-unknown}"
  say "XanMod APT suite: ${codename}"
  say "推荐安装包: ${package_name}"
  say "说明: XanMod 官方当前包含并默认启用 BBRv3（名称显示为 bbr）。"
  say "安装完成后通常需要重启服务器。"

  tmp_script="$(mktemp)"
  cat > "${tmp_script}" <<EOF
set -e
export DEBIAN_FRONTEND=noninteractive

mkdir -p /etc/apt/keyrings
rm -f /etc/apt/sources.list.d/xanmod-release.list

if command -v apt-get >/dev/null 2>&1; then
  apt-get update -y
  apt-get install -y ca-certificates curl wget gnupg lsb-release
fi

rm -f /etc/apt/keyrings/xanmod-archive-keyring.gpg
curl -fsSL https://dl.xanmod.org/archive.key | gpg --batch --yes --dearmor -o /etc/apt/keyrings/xanmod-archive-keyring.gpg
if ! curl -fsI "https://deb.xanmod.org/dists/${codename}/Release" >/dev/null 2>&1 \
  && ! curl -fsI "http://deb.xanmod.org/dists/${codename}/Release" >/dev/null 2>&1; then
  echo "XanMod APT 仓库当前不提供 ${codename} Release。"
  echo "当前可访问的 suite 通常包括 noble / bookworm / trixie / sid。"
  echo "Ubuntu 22.04 jammy 建议升级到 Ubuntu 24.04 noble，或改用受支持的 Debian/Ubuntu。"
  exit 1
fi
echo "deb [signed-by=/etc/apt/keyrings/xanmod-archive-keyring.gpg] http://deb.xanmod.org ${codename} main" > /etc/apt/sources.list.d/xanmod-release.list

apt-get update
apt-get install -y ${package_name}
EOF

  local install_rc=0
  if [ -n "${root_cmd}" ]; then
    ${root_cmd} bash "${tmp_script}" || install_rc=$?
  else
    bash "${tmp_script}" || install_rc=$?
  fi
  rm -f "${tmp_script}"

  if [ "${install_rc}" -ne 0 ]; then
    err "XanMod 安装失败（退出码 ${install_rc}），已取消重启提示。"
    return "${install_rc}"
  fi

  ok "XanMod 安装命令已执行完成。"
  warn "请确认安装日志无报错。切换到 XanMod 新内核需要重启系统。"
  prompt_read -p "是否现在重启系统以切换到新内核？(回车默认重启) [Y/n]: " reboot_now
  case "${reboot_now}" in
    n|N)
      warn "已跳过重启。你可以稍后在“系统工具 -> 重启服务器”里手动重启。"
      ;;
    *)
      option_reboot_server
      ;;
  esac
}

option_bbr_info() {
  local cc="unknown"
  local qdisc="unknown"
  local available="unknown"

  if have_cmd sysctl; then
    cc="$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || printf 'unknown')"
    qdisc="$(sysctl -n net.core.default_qdisc 2>/dev/null || printf 'unknown')"
    available="$(sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null || printf 'unknown')"
  fi

  say "${C_BOLD}${C_CYAN}BBR 状态${C_RESET}"
  say "--------------------------------------------------"
  say "当前拥塞控制算法: ${cc}"
  say "当前默认队列算法: ${qdisc}"
  say "内核支持的拥塞控制: ${available}"
  if printf '%s' "${available}" | grep -qw bbr; then
    say "BBR 支持状态: 支持"
  else
    say "BBR 支持状态: 可能不支持"
  fi
  if [ "${cc}" = "bbr" ]; then
    say "BBR 启用状态: 已启用"
  else
    say "BBR 启用状态: 未启用"
  fi
  say "--------------------------------------------------"
}

option_enable_bbr() {
  local root_cmd=""
  local tmp_script=""

  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能启用 BBR。"
    return 1
  fi

  say "即将启用 BBR。"
  say "会写入:"
  say "- /etc/modules-load.d/bbr.conf"
  say "- /etc/sysctl.d/99-vps-toolbox-bbr.conf"
  prompt_read -p "确认继续？[y/N]: " confirm
  case "${confirm}" in
    y|Y) ;;
    *)
      warn "已取消。"
      return 0
      ;;
  esac

  tmp_script="$(mktemp)"
  cat > "${tmp_script}" <<'EOF'
set -e

mkdir -p /etc/modules-load.d /etc/sysctl.d

cat > /etc/modules-load.d/bbr.conf <<'CONF'
tcp_bbr
sch_fq
CONF

cat > /etc/sysctl.d/99-vps-toolbox-bbr.conf <<'CONF'
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
CONF

modprobe sch_fq 2>/dev/null || true
modprobe tcp_bbr 2>/dev/null || true

if command -v sysctl >/dev/null 2>&1; then
  sysctl --system >/dev/null
fi
EOF

  local bbr_rc=0
  if [ -n "${root_cmd}" ]; then
    ${root_cmd} bash "${tmp_script}" || bbr_rc=$?
  else
    bash "${tmp_script}" || bbr_rc=$?
  fi
  rm -f "${tmp_script}"
  if [ "${bbr_rc}" -ne 0 ]; then
    err "启用 BBR 失败（退出码 ${bbr_rc}）。"
    return "${bbr_rc}"
  fi

  option_bbr_info
}

option_system_cleanup() {
  local root_cmd=""
  local tmp_script=""

  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能执行系统清理。"
    return 1
  fi

  say "即将执行系统清理："
  say "- apt / dnf / yum 缓存清理"
  say "- 无用依赖清理"
  say "- journal 日志保留最近 7 天"
  prompt_read -p "确认继续？[y/N]: " confirm
  case "${confirm}" in
    y|Y) ;;
    *)
      warn "已取消。"
      return 0
      ;;
  esac

  say "清理前磁盘使用："
  df -h /

  tmp_script="$(mktemp)"
  cat > "${tmp_script}" <<'EOF'
set -e

if command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -y >/dev/null 2>&1 || true
  apt-get autoremove -y
  apt-get autoclean -y
  apt-get clean -y
elif command -v dnf >/dev/null 2>&1; then
  dnf autoremove -y || true
  dnf clean all || true
elif command -v yum >/dev/null 2>&1; then
  yum autoremove -y || true
  yum clean all || true
fi

if command -v journalctl >/dev/null 2>&1; then
  journalctl --vacuum-time=7d || true
fi
EOF

  local cleanup_rc=0
  if [ -n "${root_cmd}" ]; then
    ${root_cmd} bash "${tmp_script}" || cleanup_rc=$?
  else
    bash "${tmp_script}" || cleanup_rc=$?
  fi
  rm -f "${tmp_script}"
  if [ "${cleanup_rc}" -ne 0 ]; then
    err "系统清理执行失败（退出码 ${cleanup_rc}）。"
    return "${cleanup_rc}"
  fi

  say "清理后磁盘使用："
  df -h /
}

get_npm_summary() {
  local container_id=""
  local state=""

  if [ ! -f "${NPM_COMPOSE_FILE}" ]; then
    printf 'not-installed'
    return 0
  fi
  if ! docker_ready; then
    printf 'installed'
    return 0
  fi

  container_id="$(run_npm_compose ps -q app 2>/dev/null | head -n 1 || true)"
  if [ -z "${container_id}" ]; then
    printf 'stopped'
    return 0
  fi
  state="$(run_docker inspect --format '{{.State.Status}}' "${container_id}" 2>/dev/null || true)"
  case "${state}" in
    running|restarting|paused) printf '%s' "${state}" ;;
    *) printf 'stopped' ;;
  esac
}

npm_state_text() {
  case "$1" in
    running) printf '运行中' ;;
    restarting) printf '重启中' ;;
    paused) printf '已暂停' ;;
    stopped) printf '已停止' ;;
    installed) printf '已安装 / Docker 不可用' ;;
    *) printf '未安装' ;;
  esac
}

print_docker_npm_menu_status() {
  local running_count=0
  local total_count=0
  local npm_state=""

  npm_state="$(get_npm_summary)"
  if ! have_cmd docker; then
    say "  Docker : 未安装"
  elif ! docker_ready; then
    say "  Docker : 已安装，但服务不可用或当前用户无权限"
  else
    running_count="$(run_docker ps -q 2>/dev/null | awk 'NF {count++} END {print count+0}')"
    total_count="$(run_docker ps -aq 2>/dev/null | awk 'NF {count++} END {print count+0}')"
    say "  Docker : 就绪（运行 ${running_count} / 总计 ${total_count}）"
  fi
  say "  NPM    : $(npm_state_text "${npm_state}")"
}

option_docker_status() {
  local running_count=0
  local total_count=0
  local npm_state=""
  local panel_ip=""

  say "${C_BOLD}${C_CYAN}Docker + NPM 状态总览${C_RESET}"
  print_divider
  if ! have_cmd docker; then
    warn "当前系统未安装 Docker。可返回后选择安装管理。"
    return 0
  fi

  docker --version 2>/dev/null || true
  if docker compose version >/dev/null 2>&1; then
    docker compose version 2>/dev/null || true
  elif have_cmd docker-compose; then
    docker-compose --version 2>/dev/null || true
  else
    warn "未检测到 Docker Compose。"
  fi

  if ! docker_ready; then
    warn "Docker 服务不可用，或当前用户没有访问权限。"
    have_cmd systemctl && systemctl --no-pager --full status docker 2>/dev/null | sed -n '1,8p' || true
    return 0
  fi

  run_docker info --format 'Server: {{.ServerVersion}} | Storage: {{.Driver}} | Root: {{.DockerRootDir}}' 2>/dev/null || true
  running_count="$(run_docker ps -q 2>/dev/null | awk 'NF {count++} END {print count+0}')"
  total_count="$(run_docker ps -aq 2>/dev/null | awk 'NF {count++} END {print count+0}')"
  say "容器: 运行 ${running_count} / 停止 $((total_count - running_count)) / 总计 ${total_count}"

  npm_state="$(get_npm_summary)"
  say "NPM: $(npm_state_text "${npm_state}")"
  if [ -f "${NPM_COMPOSE_FILE}" ]; then
    say "配置: ${NPM_COMPOSE_FILE}"
    panel_ip="$(get_primary_ip)"
    say "面板: http://${panel_ip:-服务器IP}:81"
    if have_cmd curl && curl -fsS --max-time 3 http://127.0.0.1:81 >/dev/null 2>&1; then
      ok "健康检查: 127.0.0.1:81 可访问"
    else
      warn "健康检查: 127.0.0.1:81 暂不可访问"
    fi
  fi
  print_divider
  run_docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}' 2>/dev/null || true
}

docker_container_record_count() {
  run_docker ps -aq 2>/dev/null | awk 'NF {count++} END {print count+0}'
}

option_docker_list_all() {
  local index=0
  local total_count=0
  local name=""
  local status=""
  local ports=""
  local image=""

  if ! docker_ready; then
    warn "Docker 服务不可用，或当前用户没有访问权限。"
    return 0
  fi
  total_count="$(docker_container_record_count)"
  if [ "${total_count}" -eq 0 ]; then
    warn "当前没有容器。"
    return 0
  fi

  say "${C_BOLD}${C_CYAN}Docker 容器列表${C_RESET}"
  print_divider
  while IFS='|' read -r name status ports image; do
    [ -n "${name}" ] || continue
    index=$((index + 1))
    say "[${index}] ${name}  [${status}]"
    say "    镜像: ${image}"
    say "    端口: ${ports:-无}"
    [ "${index}" -ge "${total_count}" ] || printf '\n'
  done < <(run_docker ps -a --format '{{.Names}}|{{.Status}}|{{.Ports}}|{{.Image}}')
  print_divider
}

docker_resolve_container() {
  local selector="$1"
  local resolved=""

  if printf '%s' "${selector}" | grep -Eq '^[0-9]+$'; then
    resolved="$(run_docker ps -a --format '{{.Names}}' | sed -n "${selector}p")"
  else
    resolved="$(run_docker inspect --type container --format '{{.Name}}' "${selector}" 2>/dev/null | sed 's#^/##' || true)"
  fi
  printf '%s' "${resolved}"
}

choose_docker_container() {
  local result_var="$1"
  local action_label="$2"
  local selector=""
  local resolved_name=""

  if ! docker_ready; then
    warn "Docker 服务不可用，或当前用户没有访问权限。"
    return 1
  fi
  if [ "$(docker_container_record_count)" -eq 0 ]; then
    warn "当前没有容器。"
    return 1
  fi

  option_docker_list_all
  prompt_read -p "请输入要${action_label}的容器序号、名称或 ID: " selector
  resolved_name="$(docker_resolve_container "${selector}")"
  if [ -z "${resolved_name}" ]; then
    err "未找到对应容器。"
    return 1
  fi
  printf -v "${result_var}" '%s' "${resolved_name}"
}

option_docker_control_one() {
  local action="$1"
  local action_label="$2"
  local container_name=""
  choose_docker_container container_name "${action_label}" || return 0
  run_docker "${action}" "${container_name}"
}

option_docker_logs() {
  local container_name=""
  choose_docker_container container_name "查看日志" || return 0
  run_docker logs --tail 100 "${container_name}"
}

option_docker_live_logs() {
  local container_name=""
  local rc=0
  choose_docker_container container_name "实时查看日志" || return 0
  say "按 Ctrl+C 结束实时日志并返回菜单。"
  run_docker logs -f --tail 100 "${container_name}" || rc=$?
  case "${rc}" in 0|130) return 0 ;; *) return "${rc}" ;; esac
}

option_docker_stats_one() {
  local container_name=""
  choose_docker_container container_name "查看资源占用" || return 0
  run_docker stats --no-stream --format 'table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}\t{{.NetIO}}\t{{.BlockIO}}' "${container_name}"
}

option_docker_inspect_one() {
  local container_name=""
  local port_output=""
  choose_docker_container container_name "查看详情" || return 0
  run_docker inspect --format '名称: {{.Name}}
ID: {{.Id}}
镜像: {{.Config.Image}}
状态: {{.State.Status}}
创建时间: {{.Created}}
启动时间: {{.State.StartedAt}}
重启策略: {{.HostConfig.RestartPolicy.Name}}
网络地址: {{range $name, $network := .NetworkSettings.Networks}}{{$name}}={{$network.IPAddress}} {{end}}' "${container_name}"
  say "端口映射:"
  port_output="$(run_docker port "${container_name}" 2>/dev/null || true)"
  if [ -n "${port_output}" ]; then say "${port_output}"; else say "无"; fi
}

option_docker_remove_one() {
  local container_name=""
  local state=""
  local confirm=""
  choose_docker_container container_name "删除" || return 0
  state="$(run_docker inspect --format '{{.State.Status}}' "${container_name}")"
  if [ "${state}" = "running" ]; then
    err "容器 ${container_name} 正在运行，请先停止后再删除。"
    return 1
  fi
  prompt_read -p "确认删除容器 ${container_name}？[y/N]: " confirm
  case "${confirm}" in
    y|Y) run_docker rm "${container_name}" ;;
    *) warn "已取消。" ;;
  esac
}

option_docker_start_all() {
  local ids=""
  ids="$(run_docker ps -aq 2>/dev/null || true)"
  if [ -z "${ids}" ]; then
    warn "当前没有容器。"
    return 0
  fi
  run_docker start ${ids}
}

option_docker_stop_all() {
  local ids=""
  ids="$(run_docker ps -q 2>/dev/null || true)"
  if [ -z "${ids}" ]; then
    warn "当前没有运行中的容器。"
    return 0
  fi
  run_docker stop ${ids}
}

option_docker_restart_all() {
  local ids=""
  ids="$(run_docker ps -q 2>/dev/null || true)"
  if [ -z "${ids}" ]; then
    warn "当前没有运行中的容器。"
    return 0
  fi
  run_docker restart ${ids}
}

option_npm_status() {
  local state=""
  local panel_ip=""
  if [ ! -f "${NPM_COMPOSE_FILE}" ]; then
    warn "未发现 NPM 安装目录 ${NPM_DIR}。"
    return 0
  fi
  if ! docker_ready; then
    err "Docker 服务不可用，无法查询 NPM。"
    return 1
  fi
  state="$(get_npm_summary)"
  panel_ip="$(get_primary_ip)"
  say "${C_BOLD}${C_CYAN}Nginx Proxy Manager${C_RESET}"
  print_divider
  say "状态: $(npm_state_text "${state}")"
  say "目录: ${NPM_DIR}"
  say "面板: http://${panel_ip:-服务器IP}:81"
  run_npm_compose ps || true
  if have_cmd curl && curl -fsS --max-time 3 http://127.0.0.1:81 >/dev/null 2>&1; then
    ok "健康检查通过。"
  else
    warn "81 端口暂不可访问。"
  fi
}

option_npm_start() {
  run_npm_compose up -d
}

option_npm_stop() {
  run_npm_compose stop
}

option_npm_restart() {
  run_npm_compose restart
}

option_npm_logs() {
  run_npm_compose logs --tail 100
}

option_npm_update() {
  local confirm=""
  prompt_read -p "确认拉取最新 NPM 镜像并重新创建容器？[y/N]: " confirm
  case "${confirm}" in
    y|Y)
      run_npm_compose pull || return 1
      run_npm_compose up -d || return 1
      option_npm_status
      ;;
    *) warn "已取消。" ;;
  esac
}

option_npm_backup() {
  local backup_dir="${CURRENT_HOME}/taobox-backups"
  local backup_file="${backup_dir}/npm-$(date +%Y%m%d-%H%M%S).tar.gz"
  local was_running=0
  local rc=0
  local npm_state=""

  if [ ! -d "${NPM_DIR}" ]; then
    warn "未发现 NPM 数据目录 ${NPM_DIR}。"
    return 0
  fi
  mkdir -p "${backup_dir}" || return 1
  npm_state="$(get_npm_summary)"
  case "${npm_state}" in
    running|restarting|paused)
      was_running=1
      say "为保证 SQLite 数据一致，将短暂停止 NPM。"
      run_npm_compose stop || return 1
      ;;
  esac

  run_root tar -czf "${backup_file}" -C /opt npm || rc=$?
  if [ "${was_running}" -eq 1 ]; then
    run_npm_compose up -d || warn "备份后未能自动启动 NPM，请手动检查。"
  fi
  if [ "${rc}" -ne 0 ]; then
    err "NPM 备份失败。"
    return "${rc}"
  fi
  if [ "$(id -u)" -ne 0 ]; then
    run_root chown "$(id -u):$(id -g)" "${backup_file}" || true
  fi
  ok "NPM 备份完成: ${backup_file}"
}

option_docker_images() {
  if ! docker_ready; then
    warn "Docker 服务不可用，或当前用户没有访问权限。"
    return 0
  fi
  run_docker images --format 'table {{.Repository}}:{{.Tag}}\t{{.ID}}\t{{.CreatedSince}}\t{{.Size}}'
}

option_docker_disk_usage() {
  if ! docker_ready; then
    warn "Docker 服务不可用，或当前用户没有访问权限。"
    return 0
  fi
  run_docker system df
}

option_docker_prune_stopped() {
  local confirm=""
  prompt_read -p "确认清理所有已停止容器？[y/N]: " confirm
  case "${confirm}" in y|Y) run_docker container prune -f ;; *) warn "已取消。" ;; esac
}

option_docker_prune_images() {
  local confirm=""
  prompt_read -p "确认清理悬空镜像？[y/N]: " confirm
  case "${confirm}" in y|Y) run_docker image prune -f ;; *) warn "已取消。" ;; esac
}

option_docker_prune_build_cache() {
  local confirm=""
  prompt_read -p "确认清理 Docker 构建缓存？[y/N]: " confirm
  case "${confirm}" in y|Y) run_docker builder prune -f ;; *) warn "已取消。" ;; esac
}

option_docker_prune() {
  local confirm=""
  prompt_read -p "确认清理未使用的容器、网络、悬空镜像和构建缓存（不删除数据卷）？[y/N]: " confirm
  case "${confirm}" in y|Y) run_docker system prune -f ;; *) warn "已取消。" ;; esac
}

option_docker_prune_all_images() {
  local confirm=""
  warn "此操作会删除所有未被容器使用的镜像，但不会删除数据卷。"
  prompt_read -p "确认执行 docker system prune -a -f？[y/N]: " confirm
  case "${confirm}" in y|Y) run_docker system prune -a -f ;; *) warn "已取消。" ;; esac
}

is_valid_port() {
  local port="$1"
  case "${port}" in
    ''|*[!0-9]*) return 1 ;;
  esac
  [ "${port}" -ge 1 ] 2>/dev/null && [ "${port}" -le 65535 ] 2>/dev/null
}

realm_release_target() {
  case "$(uname -m 2>/dev/null)" in
    x86_64|amd64) printf 'x86_64-unknown-linux-musl' ;;
    aarch64|arm64) printf 'aarch64-unknown-linux-musl' ;;
    armv7l|armv7) printf 'armv7-unknown-linux-musleabihf' ;;
    armv6l|arm) printf 'arm-unknown-linux-musleabihf' ;;
    *) return 1 ;;
  esac
}

normalize_realm_host() {
  local host="$1"
  case "${host}" in
    \[*\]) host="${host#\[}"; host="${host%\]}" ;;
  esac
  printf '%s' "${host}"
}

is_valid_realm_host() {
  local host=""
  host="$(normalize_realm_host "$1")"
  [ -n "${host}" ] || return 1
  printf '%s' "${host}" | grep -Eq '^[A-Za-z0-9._:%-]+$'
}

is_valid_realm_listen_host() {
  local host=""
  host="$(normalize_realm_host "$1")"
  printf '%s' "${host}" | grep -Eq '^([0-9]{1,3}\.){3}[0-9]{1,3}$|^[0-9A-Fa-f:]+(%[A-Za-z0-9_.-]+)?$'
}

is_valid_realm_rule_name() {
  [ -n "$1" ] && printf '%s' "$1" | grep -Eq '^[A-Za-z0-9_.-]+$'
}

format_realm_address() {
  local host=""
  local port="$2"
  host="$(normalize_realm_host "$1")"
  case "${host}" in
    *:*) printf '[%s]:%s' "${host}" "${port}" ;;
    *) printf '%s:%s' "${host}" "${port}" ;;
  esac
}

realm_protocol_label() {
  case "$1" in
    tcp) printf 'TCP' ;;
    udp) printf 'UDP' ;;
    both) printf 'TCP+UDP' ;;
    *) printf '%s' "$1" ;;
  esac
}

realm_rules_record_count() {
  local rules_file="${1:-${REALM_RULES_FILE}}"
  [ -r "${rules_file}" ] || { printf '0'; return 0; }
  awk -F '\t' 'NF >= 7 && $1 !~ /^#/ {n++} END {print n+0}' "${rules_file}"
}

realm_enabled_rule_count() {
  local rules_file="${1:-${REALM_RULES_FILE}}"
  [ -r "${rules_file}" ] || { printf '0'; return 0; }
  awk -F '\t' 'NF >= 7 && $1 !~ /^#/ && $2 == "1" {n++} END {print n+0}' "${rules_file}"
}

realm_build_config() {
  local rules_file="$1"
  local output_file="$2"
  local name=""
  local enabled=""
  local listen_host=""
  local listen_port=""
  local remote_host=""
  local remote_port=""
  local protocol=""
  local listen_address=""
  local remote_address=""
  local no_tcp="false"
  local use_udp="false"

  cat > "${output_file}" <<'EOF'
# Managed by TaoBox
[log]
level = "warn"
output = "stdout"

[network]
no_tcp = false
use_udp = true
tcp_timeout = 5
udp_timeout = 30
EOF

  [ -r "${rules_file}" ] || return 0

  while IFS=$'\t' read -r name enabled listen_host listen_port remote_host remote_port protocol; do
    [ -n "${name}" ] || continue
    case "${name}" in \#*) continue ;; esac
    [ "${enabled}" = "1" ] || continue

    listen_address="$(format_realm_address "${listen_host}" "${listen_port}")"
    remote_address="$(format_realm_address "${remote_host}" "${remote_port}")"
    case "${protocol}" in
      tcp) no_tcp="false"; use_udp="false" ;;
      udp) no_tcp="true"; use_udp="true" ;;
      both) no_tcp="false"; use_udp="true" ;;
      *) continue ;;
    esac

    cat >> "${output_file}" <<EOF

# TaoBox rule: ${name}
[[endpoints]]
listen = "${listen_address}"
remote = "${remote_address}"

[endpoints.network]
no_tcp = ${no_tcp}
use_udp = ${use_udp}
EOF
  done < "${rules_file}"
}

realm_write_service_file() {
  local output_file="$1"
  cat > "${output_file}" <<EOF
# Managed by TaoBox
[Unit]
Description=Realm Port Forwarding managed by TaoBox
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
ExecStart=${REALM_BIN} -c ${REALM_CONFIG}
Restart=always
RestartSec=3
LimitNOFILE=1048576
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
EOF
}

realm_is_managed_install() {
  [ -f "${REALM_SERVICE}" ] && grep -Fqs '# Managed by TaoBox' "${REALM_SERVICE}"
}

realm_restore_previous_files() {
  local had_rules="$1"
  local old_rules="$2"
  local had_config="$3"
  local old_config="$4"

  if [ "${had_rules}" = "1" ]; then
    run_root install -m 0644 "${old_rules}" "${REALM_RULES_FILE}" || true
  else
    run_root rm -f "${REALM_RULES_FILE}" || true
  fi
  if [ "${had_config}" = "1" ]; then
    run_root install -m 0644 "${old_config}" "${REALM_CONFIG}" || true
  else
    run_root rm -f "${REALM_CONFIG}" || true
  fi

  if [ "$(realm_enabled_rule_count "${old_rules}")" -gt 0 ]; then
    run_root systemctl enable realm >/dev/null 2>&1 || true
    run_root systemctl restart realm >/dev/null 2>&1 || true
  else
    run_root systemctl disable --now realm >/dev/null 2>&1 || true
  fi
}

realm_apply_rules_file() {
  local new_rules="$1"
  local tmp_config=""
  local old_rules=""
  local old_config=""
  local had_rules=0
  local had_config=0
  local enabled_count=0
  local write_failed=0

  if [ ! -x "${REALM_BIN}" ] || [ ! -f "${REALM_SERVICE}" ]; then
    err "Realm 尚未安装，请先选择安装 / 更新 Realm。"
    return 1
  fi

  tmp_config="$(mktemp)"
  old_rules="$(mktemp)"
  old_config="$(mktemp)"
  if [ -f "${REALM_RULES_FILE}" ]; then
    cp "${REALM_RULES_FILE}" "${old_rules}"
    had_rules=1
  fi
  if [ -f "${REALM_CONFIG}" ]; then
    cp "${REALM_CONFIG}" "${old_config}"
    had_config=1
  fi

  realm_build_config "${new_rules}" "${tmp_config}"
  if ! run_root install -d -m 0755 "${REALM_DIR}"; then
    write_failed=1
  elif [ "${new_rules}" != "${REALM_RULES_FILE}" ] \
    && ! run_root install -m 0644 "${new_rules}" "${REALM_RULES_FILE}"; then
    write_failed=1
  elif ! run_root install -m 0644 "${tmp_config}" "${REALM_CONFIG}"; then
    write_failed=1
  elif ! run_root systemctl daemon-reload; then
    write_failed=1
  fi

  if [ "${write_failed}" -ne 0 ]; then
    err "写入 Realm 配置失败。"
    realm_restore_previous_files "${had_rules}" "${old_rules}" "${had_config}" "${old_config}"
    rm -f "${tmp_config}" "${old_rules}" "${old_config}"
    return 1
  fi

  enabled_count="$(realm_enabled_rule_count "${new_rules}")"
  if [ "${enabled_count}" -gt 0 ]; then
    if ! run_root systemctl enable realm >/dev/null 2>&1 \
      || ! run_root systemctl restart realm; then
      err "Realm 启动失败，已回滚到修改前的配置。"
      run_root journalctl -u realm -n 30 --no-pager 2>/dev/null || true
      realm_restore_previous_files "${had_rules}" "${old_rules}" "${had_config}" "${old_config}"
      rm -f "${tmp_config}" "${old_rules}" "${old_config}"
      return 1
    fi
  else
    run_root systemctl disable --now realm >/dev/null 2>&1 || true
  fi

  rm -f "${tmp_config}" "${old_rules}" "${old_config}"
}

realm_open_active_firewall_port() {
  local port="$1"
  local protocol="$2"
  local proto=""

  case "${protocol}" in
    tcp) proto="tcp" ;;
    udp) proto="udp" ;;
    both)
      realm_open_active_firewall_port "${port}" tcp
      realm_open_active_firewall_port "${port}" udp
      return 0
      ;;
    *) return 0 ;;
  esac

  if have_cmd ufw && ufw status 2>/dev/null | grep -q 'Status: active'; then
    run_root ufw allow "${port}/${proto}" >/dev/null
    ok "已放行 UFW 端口 ${port}/${proto}"
    return 0
  fi

  if have_cmd firewall-cmd && firewall-cmd --state >/dev/null 2>&1; then
    run_root firewall-cmd --permanent --add-port="${port}/${proto}" >/dev/null
    run_root firewall-cmd --reload >/dev/null
    ok "已放行 firewalld 端口 ${port}/${proto}"
    return 0
  fi

  warn "未检测到已启用的 UFW / firewalld，请确认云防火墙和系统防火墙已放行 ${port}/${proto}。"
}

realm_rules_conflict() {
  local rules_file="$1"
  local listen_host="$2"
  local listen_port="$3"
  local protocol="$4"
  local ignore_name="${5:-}"

  [ -r "${rules_file}" ] || return 1
  awk -F '\t' -v host="${listen_host}" -v port="${listen_port}" -v proto="${protocol}" -v ignore="${ignore_name}" '
    function overlaps(a, b) { return a == "both" || b == "both" || a == b }
    NF >= 7 && $1 !~ /^#/ && $1 != ignore && $3 == host && $4 == port && overlaps($7, proto) { found=1 }
    END { exit found ? 0 : 1 }
  ' "${rules_file}"
}

option_install_realm() {
  local target=""
  local asset=""
  local url=""
  local tmp_dir=""
  local tmp_rules=""
  local tmp_service=""
  local download_ok=0

  if [ "$(uname -s 2>/dev/null)" != "Linux" ]; then
    err "Realm 安装仅支持 Linux。"
    return 1
  fi
  if ! have_cmd systemctl; then
    err "当前系统没有 systemd/systemctl，暂不支持自动管理 Realm。"
    return 1
  fi
  if [ -e "${REALM_SERVICE}" ] && ! realm_is_managed_install; then
    err "检测到非 TaoBox 管理的 ${REALM_SERVICE}，为避免覆盖已停止安装。"
    return 1
  fi
  if [ -e "${REALM_BIN}" ] && [ ! -e "${REALM_SERVICE}" ] && [ ! -e "${REALM_RULES_FILE}" ]; then
    err "检测到已有 ${REALM_BIN}，但没有 TaoBox 管理标记，未自动接管。"
    return 1
  fi

  if ! target="$(realm_release_target)"; then
    err "Realm 暂不支持当前架构: $(uname -m 2>/dev/null)"
    return 1
  fi

  if ! have_cmd tar || { ! have_cmd curl && ! have_cmd wget; }; then
    if ! have_cmd apt-get; then
      err "缺少 tar/curl/wget，且当前系统没有 apt-get。"
      return 1
    fi
    say "正在安装 Realm 下载依赖..."
    if ! run_root apt-get update \
      || ! run_root apt-get install -y ca-certificates curl tar; then
      err "Realm 下载依赖安装失败。"
      return 1
    fi
  fi

  asset="realm-${target}.tar.gz"
  url="https://github.com/zhboner/realm/releases/latest/download/${asset}"
  tmp_dir="$(mktemp -d)"
  say "正在下载 Realm 官方最新版本 (${target})..."
  if have_cmd curl; then
    if curl -fL --retry 3 -H "Cache-Control: no-cache" \
      "${url}" -o "${tmp_dir}/${asset}"; then
      download_ok=1
    fi
  elif have_cmd wget; then
    if wget -O "${tmp_dir}/${asset}" --header="Cache-Control: no-cache" \
      "${url}"; then
      download_ok=1
    fi
  fi

  if [ "${download_ok}" -ne 1 ] \
    || ! tar -xzf "${tmp_dir}/${asset}" -C "${tmp_dir}" \
    || [ ! -s "${tmp_dir}/realm" ]; then
    rm -rf "${tmp_dir}"
    err "Realm 下载或解压失败。"
    return 1
  fi
  chmod +x "${tmp_dir}/realm"
  if ! "${tmp_dir}/realm" --version >/dev/null 2>&1; then
    rm -rf "${tmp_dir}"
    err "下载的 Realm 二进制无法运行。"
    return 1
  fi

  tmp_service="${tmp_dir}/realm.service"
  realm_write_service_file "${tmp_service}"
  if ! run_root install -d -m 0755 "${REALM_DIR}" \
    || ! run_root install -m 0755 "${tmp_dir}/realm" "${REALM_BIN}" \
    || ! run_root install -m 0644 "${tmp_service}" "${REALM_SERVICE}"; then
    rm -rf "${tmp_dir}"
    err "Realm 二进制或 systemd 服务安装失败。"
    return 1
  fi

  if [ ! -f "${REALM_RULES_FILE}" ]; then
    tmp_rules="${tmp_dir}/taobox-rules.tsv"
    printf '# name\tenabled\tlisten_host\tlisten_port\tremote_host\tremote_port\tprotocol\n' > "${tmp_rules}"
    if ! run_root install -m 0644 "${tmp_rules}" "${REALM_RULES_FILE}"; then
      rm -rf "${tmp_dir}"
      err "Realm 规则文件初始化失败。"
      return 1
    fi
  fi

  if ! realm_apply_rules_file "${REALM_RULES_FILE}"; then
    rm -rf "${tmp_dir}"
    return 1
  fi

  print_divider
  ok "Realm 安装 / 更新完成。"
  "${REALM_BIN}" --version 2>/dev/null || true
  say "规则文件: ${REALM_RULES_FILE}"
  say "配置文件: ${REALM_CONFIG}"
  print_divider
  rm -rf "${tmp_dir}"
}

realm_ensure_installed() {
  if [ -x "${REALM_BIN}" ] && realm_is_managed_install; then
    return 0
  fi
  warn "尚未安装 TaoBox 管理的 Realm，正在先执行安装。"
  option_install_realm
}

option_add_realm_rule() {
  local name=""
  local listen_host=""
  local listen_port=""
  local remote_host=""
  local remote_port=""
  local protocol_choice=""
  local protocol=""
  local tmp_rules=""

  realm_ensure_installed || return 1
  prompt_read -p "规则名称（字母/数字/._-）: " name
  if ! is_valid_realm_rule_name "${name}"; then
    err "规则名称无效，只允许字母、数字、点、下划线和短横线。"
    return 1
  fi
  if awk -F '\t' -v name="${name}" 'NF >= 7 && $1 == name {found=1} END {exit found ? 0 : 1}' "${REALM_RULES_FILE}"; then
    err "规则名称 ${name} 已存在。"
    return 1
  fi

  prompt_read -p "监听 IP [0.0.0.0]: " listen_host
  listen_host="$(normalize_realm_host "${listen_host:-0.0.0.0}")"
  if ! is_valid_realm_listen_host "${listen_host}"; then
    err "监听 IP 格式无效。示例: 0.0.0.0 或 ::"
    return 1
  fi
  prompt_read -p "监听端口: " listen_port
  if ! is_valid_port "${listen_port}"; then
    err "监听端口必须是 1-65535。"
    return 1
  fi
  prompt_read -p "目标 IP 或域名: " remote_host
  remote_host="$(normalize_realm_host "${remote_host}")"
  if ! is_valid_realm_host "${remote_host}"; then
    err "目标 IP 或域名格式无效。"
    return 1
  fi
  prompt_read -p "目标端口: " remote_port
  if ! is_valid_port "${remote_port}"; then
    err "目标端口必须是 1-65535。"
    return 1
  fi
  prompt_read -p "协议 [1=TCP, 2=UDP, 3=TCP+UDP，默认 3]: " protocol_choice
  case "${protocol_choice:-3}" in
    1|tcp|TCP) protocol="tcp" ;;
    2|udp|UDP) protocol="udp" ;;
    3|both|BOTH) protocol="both" ;;
    *) err "协议选择无效。"; return 1 ;;
  esac

  if realm_rules_conflict "${REALM_RULES_FILE}" "${listen_host}" "${listen_port}" "${protocol}"; then
    err "监听地址 ${listen_host}:${listen_port} 与现有规则协议冲突。"
    return 1
  fi

  tmp_rules="$(mktemp)"
  cp "${REALM_RULES_FILE}" "${tmp_rules}"
  printf '%s\t1\t%s\t%s\t%s\t%s\t%s\n' \
    "${name}" "${listen_host}" "${listen_port}" "${remote_host}" "${remote_port}" "${protocol}" >> "${tmp_rules}"
  if ! realm_apply_rules_file "${tmp_rules}"; then
    rm -f "${tmp_rules}"
    return 1
  fi
  rm -f "${tmp_rules}"

  case "${listen_host}" in
    127.*|::1) ;;
    *) realm_open_active_firewall_port "${listen_port}" "${protocol}" || true ;;
  esac
  ok "已添加并启用 Realm 规则 ${name}: $(format_realm_address "${listen_host}" "${listen_port}") -> $(format_realm_address "${remote_host}" "${remote_port}") ($(realm_protocol_label "${protocol}"))"
}

option_list_realm_rules() {
  local count=0
  local index=0
  local name=""
  local enabled=""
  local listen_host=""
  local listen_port=""
  local remote_host=""
  local remote_port=""
  local protocol=""
  local state=""
  count="$(realm_rules_record_count)"
  say "${C_BOLD}${C_CYAN}Realm 转发规则${C_RESET}"
  print_divider
  if [ "${count}" -eq 0 ]; then
    warn "当前没有转发规则。"
    return 0
  fi
  while IFS=$'\t' read -r name enabled listen_host listen_port remote_host remote_port protocol; do
    [ -n "${name}" ] || continue
    case "${name}" in \#*) continue ;; esac
    index=$((index + 1))
    if [ "${enabled}" = "1" ]; then state="启用"; else state="停用"; fi
    printf '[%d] %s  [%s]  [%s]\n' "${index}" "${name}" "${state}" "$(realm_protocol_label "${protocol}")"
    say "    监听: $(format_realm_address "${listen_host}" "${listen_port}")"
    say "    目标: $(format_realm_address "${remote_host}" "${remote_port}")"
    [ "${index}" -ge "${count}" ] || printf '\n'
  done < "${REALM_RULES_FILE}"
  print_divider
}

realm_resolve_rule_name() {
  local selector="$1"
  if printf '%s' "${selector}" | grep -Eq '^[0-9]+$'; then
    awk -F '\t' -v wanted="${selector}" 'NF >= 7 && $1 !~ /^#/ {n++; if (n == wanted) {print $1; exit}}' "${REALM_RULES_FILE}"
  else
    awk -F '\t' -v wanted="${selector}" 'NF >= 7 && $1 == wanted {print $1; exit}' "${REALM_RULES_FILE}"
  fi
}

option_toggle_realm_rule() {
  local selector=""
  local name=""
  local current=""
  local next=""
  local tmp_rules=""
  local listen_port=""
  local listen_host=""
  local protocol=""

  if [ "$(realm_rules_record_count)" -eq 0 ]; then
    warn "当前没有转发规则。"
    return 0
  fi
  option_list_realm_rules
  prompt_read -p "请输入要启用 / 停用的规则序号或名称: " selector
  name="$(realm_resolve_rule_name "${selector}")"
  if [ -z "${name}" ]; then
    err "未找到对应规则。"
    return 1
  fi

  current="$(awk -F '\t' -v name="${name}" '$1 == name {print $2; exit}' "${REALM_RULES_FILE}")"
  if [ "${current}" = "1" ]; then next="0"; else next="1"; fi
  tmp_rules="$(mktemp)"
  awk -F '\t' -v OFS='\t' -v name="${name}" -v state="${next}" '$1 == name {$2=state} {print}' \
    "${REALM_RULES_FILE}" > "${tmp_rules}"
  if ! realm_apply_rules_file "${tmp_rules}"; then
    rm -f "${tmp_rules}"
    return 1
  fi
  rm -f "${tmp_rules}"

  if [ "${next}" = "1" ]; then
    IFS=$'\t' read -r listen_host listen_port protocol < <(awk -F '\t' -v OFS='\t' -v name="${name}" '$1 == name {print $3,$4,$7; exit}' "${REALM_RULES_FILE}")
    case "${listen_host}" in
      127.*|::1) ;;
      *) realm_open_active_firewall_port "${listen_port}" "${protocol}" || true ;;
    esac
    ok "规则 ${name} 已启用。"
  else
    ok "规则 ${name} 已停用。"
  fi
}

option_delete_realm_rule() {
  local selector=""
  local name=""
  local confirm=""
  local tmp_rules=""

  if [ "$(realm_rules_record_count)" -eq 0 ]; then
    warn "当前没有转发规则。"
    return 0
  fi
  option_list_realm_rules
  prompt_read -p "请输入要删除的规则序号或名称: " selector
  name="$(realm_resolve_rule_name "${selector}")"
  if [ -z "${name}" ]; then
    err "未找到对应规则。"
    return 1
  fi
  prompt_read -p "确认删除规则 ${name}？[y/N]: " confirm
  case "${confirm}" in y|Y) ;; *) warn "已取消。"; return 0 ;; esac

  tmp_rules="$(mktemp)"
  awk -F '\t' -v name="${name}" '$1 != name {print}' "${REALM_RULES_FILE}" > "${tmp_rules}"
  if ! realm_apply_rules_file "${tmp_rules}"; then
    rm -f "${tmp_rules}"
    return 1
  fi
  rm -f "${tmp_rules}"
  ok "规则 ${name} 已删除。"
  warn "为避免影响其他服务，系统防火墙中的旧端口放行规则未自动删除。"
}

option_realm_status() {
  local service_state=""
  local enabled_state=""
  local service_color="${C_YELLOW}"
  local enabled_color="${C_YELLOW}"
  say "${C_BOLD}${C_CYAN}Realm 状态${C_RESET}"
  print_divider
  if [ -x "${REALM_BIN}" ]; then
    "${REALM_BIN}" --version 2>/dev/null || true
  else
    warn "Realm 未安装。"
    return 0
  fi
  service_state="$(systemctl is-active realm 2>/dev/null || true)"
  enabled_state="$(systemctl is-enabled realm 2>/dev/null || true)"
  case "${service_state}" in
    active) service_color="${C_GREEN}" ;;
    failed|inactive) service_color="${C_RED}" ;;
  esac
  case "${enabled_state}" in
    enabled) enabled_color="${C_GREEN}" ;;
    disabled|masked) enabled_color="${C_RED}" ;;
  esac
  say "规则总数: $(realm_rules_record_count)"
  say "启用规则: $(realm_enabled_rule_count)"
  printf '服务状态: %s%s%s\n' "${service_color}" "${service_state:-inactive}" "${C_RESET}"
  printf '开机启动: %s%s%s\n' "${enabled_color}" "${enabled_state:-disabled}" "${C_RESET}"
  print_divider
  SYSTEMD_COLORS=1 SYSTEMD_URLIFY=0 systemctl --no-pager --full status realm 2>/dev/null || true
}

option_realm_logs() {
  if ! have_cmd journalctl; then
    warn "当前系统没有 journalctl。"
    return 0
  fi
  journalctl -u realm -n 100 --no-pager || true
}

option_uninstall_realm() {
  local confirm=""
  local root_cmd=""

  if [ ! -e "${REALM_BIN}" ] && [ ! -e "${REALM_SERVICE}" ] && [ ! -d "${REALM_DIR}" ]; then
    warn "Realm 尚未安装。"
    return 0
  fi
  if [ -e "${REALM_SERVICE}" ] && ! realm_is_managed_install; then
    err "检测到非 TaoBox 管理的 Realm 服务，未执行卸载。"
    return 1
  fi
  prompt_read -p "确认卸载 Realm 并删除全部转发规则？[y/N]: " confirm
  case "${confirm}" in y|Y) ;; *) warn "已取消。"; return 0 ;; esac
  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限。"
    return 1
  fi

  run_root systemctl disable --now realm >/dev/null 2>&1 || true
  run_root rm -f "${REALM_SERVICE}" "${REALM_BIN}"
  run_root rm -rf "${REALM_DIR}"
  run_root systemctl daemon-reload
  run_root systemctl reset-failed realm >/dev/null 2>&1 || true
  ok "Realm 与 TaoBox 转发规则已卸载。"
  warn "系统防火墙和云防火墙中的端口放行规则未自动删除。"
}

detect_firewall_backend() {
  if have_cmd ufw; then
    printf 'ufw'
    return 0
  fi
  if have_cmd firewall-cmd && firewall-cmd --state >/dev/null 2>&1; then
    printf 'firewalld'
    return 0
  fi
  printf 'none'
}

option_firewall_status() {
  local backend=""
  backend="$(detect_firewall_backend)"
  say "${C_BOLD}${C_CYAN}防火墙状态${C_RESET}"
  say "--------------------------------------------------"
  case "${backend}" in
    ufw)
      ufw status verbose || true
      ;;
    firewalld)
      firewall-cmd --state
      firewall-cmd --list-all || true
      ;;
    *)
      warn "未检测到受支持的防火墙（ufw / firewalld）。"
      ;;
  esac
}

allow_firewall_port() {
  local port="$1"
  local proto="$2"
  local backend=""
  local root_cmd=""

  backend="$(detect_firewall_backend)"
  if [ "${backend}" = "none" ]; then
    warn "未检测到受支持的防火墙（ufw / firewalld）。"
    return 1
  fi

  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能修改防火墙。"
    return 1
  fi

  case "${backend}" in
    ufw)
      if [ -n "${root_cmd}" ]; then
        ${root_cmd} ufw allow "${port}/${proto}"
      else
        ufw allow "${port}/${proto}"
      fi

      if ufw status 2>/dev/null | head -n 1 | grep -qi inactive; then
        prompt_read -p "UFW 当前未启用，是否立即启用？[y/N]: " enable_ufw
        case "${enable_ufw}" in
          y|Y)
            if [ -n "${root_cmd}" ]; then
              ${root_cmd} ufw --force enable
            else
              ufw --force enable
            fi
            ;;
        esac
      fi
      ;;
    firewalld)
      if [ -n "${root_cmd}" ]; then
        ${root_cmd} firewall-cmd --permanent --add-port="${port}/${proto}"
        ${root_cmd} firewall-cmd --reload
      else
        firewall-cmd --permanent --add-port="${port}/${proto}"
        firewall-cmd --reload
      fi
      ;;
  esac

  ok "已放行端口 ${port}/${proto}"
}

option_allow_common_ports() {
  allow_firewall_port 22 tcp
  allow_firewall_port 80 tcp
  allow_firewall_port 443 tcp
}

option_allow_custom_port() {
  local port=""
  local proto=""
  prompt_read -p "端口号 (1-65535): " port
  if ! is_valid_port "${port}"; then
    err "端口号无效，必须是 1-65535 的整数。"
    return 1
  fi
  prompt_read -p "协议 [tcp/udp/both，默认 tcp]: " proto
  proto="${proto:-tcp}"
  case "${proto}" in
    tcp|TCP)
      allow_firewall_port "${port}" tcp
      ;;
    udp|UDP)
      allow_firewall_port "${port}" udp
      ;;
    both|BOTH)
      allow_firewall_port "${port}" tcp
      allow_firewall_port "${port}" udp
      ;;
    *)
      err "无效协议: ${proto}，仅支持 tcp、udp 或 both。"
      return 1
      ;;
  esac
}

option_update_toolbox() {
  local tmp_script=""
  local api_url=""
  local raw_url=""
  local download_ok=0
  local download_tool=""

  api_url="https://api.github.com/repos/${REPO_SLUG}/contents/bootstrap-vps.sh?ref=main&ts=$(date +%s)"
  raw_url="https://raw.githubusercontent.com/${REPO_SLUG}/main/bootstrap-vps.sh?ts=$(date +%s)"

  tmp_script="$(mktemp)"
  if have_cmd curl; then
    download_tool="curl"
    if curl -fsSL \
      -H "Accept: application/vnd.github.raw" \
      -H "Cache-Control: no-cache" \
      "${api_url}" -o "${tmp_script}"; then
      download_ok=1
    fi
  elif have_cmd wget; then
    download_tool="wget"
    if wget -qO "${tmp_script}" \
      --header="Accept: application/vnd.github.raw" \
      --header="Cache-Control: no-cache" \
      "${api_url}"; then
      download_ok=1
    fi
  else
    err "需要 curl 或 wget 其中一个命令。"
    rm -f "${tmp_script}"
    return 1
  fi

  if [ "${download_ok}" -eq 1 ]; then
    if [ ! -s "${tmp_script}" ] || ! bash -n "${tmp_script}" >/dev/null 2>&1; then
      warn "GitHub API 返回的更新脚本无效，改用 raw 地址重试。"
      download_ok=0
    fi
  fi

  if [ "${download_ok}" -ne 1 ]; then
    if [ "${download_tool}" = "curl" ]; then
      if curl -fsSL -H "Cache-Control: no-cache" "${raw_url}" -o "${tmp_script}"; then
        download_ok=1
      fi
    else
      if wget -qO "${tmp_script}" --header="Cache-Control: no-cache" "${raw_url}"; then
        download_ok=1
      fi
    fi
    if [ "${download_ok}" -eq 1 ]; then
      if [ ! -s "${tmp_script}" ] || ! bash -n "${tmp_script}" >/dev/null 2>&1; then
        download_ok=0
      fi
    fi
  fi

  if [ "${download_ok}" -ne 1 ]; then
    rm -f "${tmp_script}"
    err "工具箱更新脚本下载或语法校验失败，未覆盖本地文件。"
    return 1
  fi

  chmod +x "${tmp_script}"
  if ! bash "${tmp_script}" --no-run --target "${SCRIPT_PATH}"; then
    rm -f "${tmp_script}"
    err "工具箱更新执行失败。"
    return 1
  fi
  rm -f "${tmp_script}"
  ok "工具箱已更新到最新版本。"
  say "正在重新打开工具箱..."
  exec bash "${SCRIPT_PATH}"
}

option_uninstall_toolbox() {
  local tmp_script=""
  local api_url="https://api.github.com/repos/${REPO_SLUG}/contents/scripts/uninstall-taobox.sh?ref=main&ts=$(date +%s)"
  local raw_url="https://raw.githubusercontent.com/${REPO_SLUG}/main/scripts/uninstall-taobox.sh?ts=$(date +%s)"
  local download_ok=0
  local download_tool=""
  local rc=0

  warn "卸载只会删除 TaoBox 菜单、快捷命令和 TaoBox PATH 配置。"
  say "Docker、NPM、Realm、多协议节点、证书及其他业务数据都会保留。"
  prompt_read -p "确认卸载 TaoBox？[y/N]: " confirm
  case "${confirm}" in
    y|Y|yes|YES) ;;
    *) say "已取消。"; return 0 ;;
  esac

  tmp_script="$(mktemp)"
  if have_cmd curl; then
    download_tool="curl"
    if curl -fsSL \
      -H "Accept: application/vnd.github.raw" \
      -H "Cache-Control: no-cache" \
      "${api_url}" -o "${tmp_script}"; then
      download_ok=1
    fi
  elif have_cmd wget; then
    download_tool="wget"
    if wget -qO "${tmp_script}" \
      --header="Accept: application/vnd.github.raw" \
      --header="Cache-Control: no-cache" \
      "${api_url}"; then
      download_ok=1
    fi
  fi

  if [ "${download_ok}" -eq 1 ]; then
    if [ ! -s "${tmp_script}" ] || ! bash -n "${tmp_script}" >/dev/null 2>&1; then
      download_ok=0
    fi
  fi

  if [ "${download_ok}" -ne 1 ] && [ -n "${download_tool}" ]; then
    if [ "${download_tool}" = "curl" ]; then
      if curl -fsSL -H "Cache-Control: no-cache" "${raw_url}" -o "${tmp_script}"; then
        download_ok=1
      fi
    else
      if wget -qO "${tmp_script}" --header="Cache-Control: no-cache" "${raw_url}"; then
        download_ok=1
      fi
    fi
    if [ "${download_ok}" -eq 1 ]; then
      if [ ! -s "${tmp_script}" ] || ! bash -n "${tmp_script}" >/dev/null 2>&1; then
        download_ok=0
      fi
    fi
  fi

  if [ "${download_ok}" -ne 1 ]; then
    rm -f "${tmp_script}"
    err "卸载脚本下载或校验失败。"
    return 1
  fi

  bash "${tmp_script}" --target "${SCRIPT_PATH}" --yes || rc=$?
  rm -f "${tmp_script}"
  if [ "${rc}" -eq 0 ]; then
    exit 0
  fi
  return "${rc}"
}

detect_x86_64_psabi_level() {
  awk '
    BEGIN {
      level=0
      while (!/flags/) {
        if ((getline < "/proc/cpuinfo") != 1) exit 1
      }
      if (/lm/&&/cmov/&&/cx8/&&/fpu/&&/fxsr/&&/mmx/&&/syscall/&&/sse2/) level = 1
      if (level == 1 && /cx16/&&/lahf/&&/popcnt/&&/sse4_1/&&/sse4_2/&&/ssse3/) level = 2
      if (level == 2 && /avx/&&/avx2/&&/bmi1/&&/bmi2/&&/f16c/&&/fma/&&/abm/&&/movbe/&&/xsave/) level = 3
      if (level == 3 && /avx512f/&&/avx512bw/&&/avx512cd/&&/avx512dq/&&/avx512vl/) level = 4
      if (level > 0) {
        print level
        exit 0
      }
      exit 1
    }'
}

detect_xanmod_package() {
  local level=""
  level="$(detect_x86_64_psabi_level 2>/dev/null || printf '0')"
  case "${level}" in
    4|3) printf 'linux-xanmod-x64v3' ;;
    2) printf 'linux-xanmod-x64v2' ;;
    1) printf 'linux-xanmod-lts-x64v1' ;;
    *) return 1 ;;
  esac
}

get_linux_codename() {
  if have_cmd lsb_release; then
    lsb_release -sc 2>/dev/null && return 0
  fi
  if [ -r /etc/os-release ]; then
    (
      . /etc/os-release
      if [ -n "${VERSION_CODENAME:-}" ]; then
        printf '%s\n' "${VERSION_CODENAME}"
        exit 0
      fi
      exit 1
    ) && return 0
  fi
  return 1
}

option_ping_test() {
  local target=""
  prompt_read -p "请输入目标域名或 IP: " target
  if [ -z "${target}" ]; then
    warn "目标不能为空。"
    return 0
  fi
  if have_cmd ping; then
    run_with_tty ping -c 4 "${target}"
  else
    err "当前系统没有 ping 命令。"
  fi
}

option_trace_test() {
  local target=""
  prompt_read -p "请输入目标域名或 IP: " target
  if [ -z "${target}" ]; then
    warn "目标不能为空。"
    return 0
  fi

  if have_cmd traceroute; then
    run_with_tty traceroute "${target}"
  elif have_cmd tracepath; then
    run_with_tty tracepath "${target}"
  else
    err "当前系统没有 traceroute / tracepath。"
  fi
}

option_show_ip_route() {
  if have_cmd ip; then
    ip route show
  elif have_cmd route; then
    route -n
  else
    err "当前系统没有 ip / route 命令。"
  fi
}

option_show_listening_ports() {
  if have_cmd ss; then
    ss -tulpn
  elif have_cmd netstat; then
    netstat -tulpn
  else
    err "当前系统没有 ss / netstat。"
  fi
}

option_show_top_processes() {
  say "[CPU TOP 10]"
  ps -eo pid,ppid,user,%cpu,%mem,comm --sort=-%cpu | sed -n '1,11p'
  say "--------------------------------------------------"
  say "[MEM TOP 10]"
  ps -eo pid,ppid,user,%cpu,%mem,comm --sort=-%mem | sed -n '1,11p'
}

option_show_common_service_status() {
  local services="ssh sshd nginx docker sing-box realm xray hysteria-server hysteria cloudflared"
  local svc=""
  local state=""
  local found=0

  if have_cmd systemctl; then
    say "${C_BOLD}${C_CYAN}常见服务状态${C_RESET}"
    print_divider
    for svc in ${services}; do
      if systemctl list-unit-files 2>/dev/null | awk '{print $1}' | grep -qx "${svc}.service"; then
        found=1
        state="$(systemctl is-active "${svc}" 2>/dev/null || printf 'unknown')"
        case "${state}" in
          active) printf '  %-18s %s%s%s\n' "${svc}" "${C_GREEN}" "${state}" "${C_RESET}" ;;
          failed|inactive) printf '  %-18s %s%s%s\n' "${svc}" "${C_RED}" "${state}" "${C_RESET}" ;;
          *) printf '  %-18s %s%s%s\n' "${svc}" "${C_YELLOW}" "${state}" "${C_RESET}" ;;
        esac
      fi
    done
    if [ "${found}" -eq 0 ]; then
      warn "未检测到列表中的常见 systemd 服务。"
    fi
  else
    warn "当前系统没有 systemctl，无法统一查询服务状态。"
  fi
}

option_restart_ssh_service() {
  local root_cmd=""
  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能重启 SSH 服务。"
    return 1
  fi

  prompt_read -p "确认重启 SSH 服务？[y/N]: " confirm
  case "${confirm}" in
    y|Y) ;;
    *)
      warn "已取消。"
      return 0
      ;;
  esac

  if [ -n "${root_cmd}" ]; then
    ${root_cmd} systemctl restart sshd 2>/dev/null || \
    ${root_cmd} systemctl restart ssh 2>/dev/null || \
    ${root_cmd} service sshd restart 2>/dev/null || \
    ${root_cmd} service ssh restart 2>/dev/null
  else
    systemctl restart sshd 2>/dev/null || \
    systemctl restart ssh 2>/dev/null || \
    service sshd restart 2>/dev/null || \
    service ssh restart 2>/dev/null
  fi
  ok "SSH 服务已重启。"
}

option_recent_logins() {
  if have_cmd last; then
    last -a | sed -n '1,20p'
  else
    err "当前系统没有 last 命令。"
  fi
}

option_reboot_server() {
  local root_cmd=""
  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能重启服务器。"
    return 1
  fi

  warn "重启服务器会导致当前 SSH 会话断开。"
  prompt_read -p "确认重启服务器？[y/N]: " confirm
  case "${confirm}" in
    y|Y) ;;
    *)
      warn "已取消。"
      return 0
      ;;
  esac

  if [ -n "${root_cmd}" ]; then
    ${root_cmd} reboot
  else
    reboot
  fi
}

auto_shutdown_systemd_ready() {
  if ! have_cmd systemctl || [ ! -d /run/systemd/system ]; then
    err "当前系统未运行 systemd，无法使用 VPS 到期关机。"
    return 1
  fi
}

auto_shutdown_systemctl() {
  local root_cmd="$1"
  shift
  if [ -n "${root_cmd}" ]; then
    ${root_cmd} systemctl "$@"
  else
    systemctl "$@"
  fi
}

auto_shutdown_read_expiry() {
  if [ -r "${AUTO_SHUTDOWN_EXPIRY_FILE}" ]; then
    sed -n '1p' "${AUTO_SHUTDOWN_EXPIRY_FILE}"
  fi
}

auto_shutdown_normalize_expiry() {
  local input="$1"
  local candidate=""
  local normalized=""

  if [[ "${input}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}$ ]]; then
    candidate="${input}:00"
  elif [[ "${input}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}$ ]]; then
    candidate="${input}"
  else
    return 1
  fi

  if ! normalized="$(date -d "${candidate}" '+%Y-%m-%d %H:%M:%S' 2>/dev/null)"; then
    return 1
  fi

  if [ "${normalized}" != "${candidate}" ]; then
    return 1
  fi

  printf '%s' "${normalized}"
}

auto_shutdown_add_month_expiry() {
  local expiry="$1"
  local source_date=""
  local source_month_start=""
  local target_month_start=""
  local last_day=""
  local source_day=""
  local target_day=0
  local target_date=""
  local source_time=""

  if ! source_date="$(date -d "${expiry}" '+%Y-%m-%d %H:%M:%S' 2>/dev/null)"; then
    return 1
  fi
  source_month_start="$(date -d "${source_date}" '+%Y-%m-01' 2>/dev/null)" || return 1
  target_month_start="$(date -d "${source_month_start} +1 month" '+%Y-%m-01' 2>/dev/null)" || return 1
  last_day="$(date -d "${target_month_start} +1 month -1 day" '+%d' 2>/dev/null)" || return 1
  source_day="$(date -d "${source_date}" '+%d' 2>/dev/null)" || return 1
  source_time="$(date -d "${source_date}" '+%H:%M:%S' 2>/dev/null)" || return 1

  target_day=$((10#${source_day}))
  if [ "${target_day}" -gt "$((10#${last_day}))" ]; then
    target_day=$((10#${last_day}))
  fi

  printf -v target_date '%s%02d %s' "${target_month_start:0:8}" "${target_day}" "${source_time}"
  auto_shutdown_normalize_expiry "${target_date}"
}

auto_shutdown_print_remaining() {
  local expiry_epoch="$1"
  local now_epoch="$(date +%s)"
  local remaining=$((expiry_epoch - now_epoch))
  local days=0
  local hours=0
  local minutes=0
  local seconds=0

  if [ "${remaining}" -le 0 ]; then
    warn "到期时间已到或已过期。"
    return 0
  fi

  days=$((remaining / 86400))
  hours=$(((remaining % 86400) / 3600))
  minutes=$(((remaining % 3600) / 60))
  seconds=$((remaining % 60))
  say "剩余时间: ${days} 天 ${hours} 小时 ${minutes} 分 ${seconds} 秒"
}

auto_shutdown_schedule_expiry() {
  local requested_expiry="$1"
  local normalized_expiry=""
  local expiry_epoch=""
  local now_epoch=""
  local root_cmd=""
  local shutdown_path=""
  local shutdown_args=""
  local service_tmp=""
  local timer_tmp=""
  local expiry_tmp=""

  auto_shutdown_systemd_ready || return 1
  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能设置 VPS 到期关机。"
    return 1
  fi

  if ! normalized_expiry="$(auto_shutdown_normalize_expiry "${requested_expiry}")"; then
    err "日期格式无效，必须使用 YYYY-MM-DD HH:MM 或 YYYY-MM-DD HH:MM:SS。"
    return 1
  fi
  if ! expiry_epoch="$(date -d "${normalized_expiry}" +%s 2>/dev/null)"; then
    err "无法解析到期时间。"
    return 1
  fi
  now_epoch="$(date +%s)"
  if [ "${expiry_epoch}" -le "${now_epoch}" ]; then
    err "到期时间必须晚于当前时间。"
    return 1
  fi

  shutdown_path="$(command -v shutdown 2>/dev/null || true)"
  if [ -z "${shutdown_path}" ]; then
    shutdown_path="$(command -v systemctl 2>/dev/null || true)"
    shutdown_args="poweroff"
  else
    shutdown_args="-h now"
  fi
  if [ -z "${shutdown_path}" ]; then
    err "当前系统没有 shutdown 或 systemctl 命令。"
    return 1
  fi

  service_tmp="$(mktemp)"
  timer_tmp="$(mktemp)"
  expiry_tmp="$(mktemp)"
  cat > "${service_tmp}" <<EOF
[Unit]
Description=TaoBox VPS 到期自动关机
After=network.target

[Service]
Type=oneshot
ExecStart=${shutdown_path} ${shutdown_args}
EOF

  cat > "${timer_tmp}" <<EOF
[Unit]
Description=TaoBox VPS 到期自动关机定时器

[Timer]
OnCalendar=${normalized_expiry}
Persistent=true
AccuracySec=1s
Unit=${AUTO_SHUTDOWN_SERVICE_UNIT}

[Install]
WantedBy=timers.target
EOF

  printf '%s\n' "${normalized_expiry}" > "${expiry_tmp}"

  if [ -n "${root_cmd}" ]; then
    if ! ${root_cmd} install -d -m 755 "${AUTO_SHUTDOWN_DIR}" || \
       ! ${root_cmd} install -m 644 "${service_tmp}" "${AUTO_SHUTDOWN_SERVICE_FILE}" || \
       ! ${root_cmd} install -m 644 "${timer_tmp}" "${AUTO_SHUTDOWN_TIMER_FILE}"; then
      rm -f "${service_tmp}" "${timer_tmp}" "${expiry_tmp}"
      err "写入自动关机 systemd 配置失败。"
      return 1
    fi
  else
    if ! install -d -m 755 "${AUTO_SHUTDOWN_DIR}" || \
       ! install -m 644 "${service_tmp}" "${AUTO_SHUTDOWN_SERVICE_FILE}" || \
       ! install -m 644 "${timer_tmp}" "${AUTO_SHUTDOWN_TIMER_FILE}"; then
      rm -f "${service_tmp}" "${timer_tmp}" "${expiry_tmp}"
      err "写入自动关机 systemd 配置失败。"
      return 1
    fi
  fi

  if ! auto_shutdown_systemctl "${root_cmd}" daemon-reload; then
    rm -f "${service_tmp}" "${timer_tmp}" "${expiry_tmp}"
    err "重新加载 systemd 配置失败。"
    return 1
  fi
  if ! auto_shutdown_systemctl "${root_cmd}" enable "${AUTO_SHUTDOWN_TIMER_UNIT}" >/dev/null 2>&1; then
    rm -f "${service_tmp}" "${timer_tmp}" "${expiry_tmp}"
    err "启用自动关机定时器失败。"
    return 1
  fi
  if ! auto_shutdown_systemctl "${root_cmd}" restart "${AUTO_SHUTDOWN_TIMER_UNIT}" >/dev/null 2>&1; then
    if ! auto_shutdown_systemctl "${root_cmd}" start "${AUTO_SHUTDOWN_TIMER_UNIT}" >/dev/null 2>&1; then
      rm -f "${service_tmp}" "${timer_tmp}" "${expiry_tmp}"
      err "启动自动关机定时器失败，请检查 systemd 状态。"
      return 1
    fi
  fi

  if [ -n "${root_cmd}" ]; then
    if ! ${root_cmd} install -m 644 "${expiry_tmp}" "${AUTO_SHUTDOWN_EXPIRY_FILE}"; then
      rm -f "${service_tmp}" "${timer_tmp}" "${expiry_tmp}"
      err "保存到期时间失败。"
      return 1
    fi
  else
    if ! install -m 644 "${expiry_tmp}" "${AUTO_SHUTDOWN_EXPIRY_FILE}"; then
      rm -f "${service_tmp}" "${timer_tmp}" "${expiry_tmp}"
      err "保存到期时间失败。"
      return 1
    fi
  fi

  rm -f "${service_tmp}" "${timer_tmp}" "${expiry_tmp}"
  ok "已设置 VPS 到期自动关机。"
  say "到期时间: ${normalized_expiry}"
  say "到期后将由 systemd 自动执行关机；如果到期时 VPS 正在关机或离线，重新启动后会立即执行。"
}

option_auto_shutdown_set_expiry() {
  local current_expiry=""
  local input=""

  current_expiry="$(auto_shutdown_read_expiry)"
  if [ -n "${current_expiry}" ]; then
    warn "当前已设置到期时间: ${current_expiry}"
    warn "如需替换时间，请选择“修改到期日期”。"
    return 0
  fi

  prompt_read -p "到期时间（YYYY-MM-DD HH:MM，例如 2026-09-30 23:59）: " input
  [ -n "${input}" ] || { warn "已取消。"; return 0; }
  auto_shutdown_schedule_expiry "${input}"
}

option_auto_shutdown_add_month() {
  local current_expiry=""
  local base_epoch=""
  local now_epoch=""
  local base_expiry=""
  local new_expiry=""

  current_expiry="$(auto_shutdown_read_expiry)"
  if [ -z "${current_expiry}" ]; then
    warn "当前还没有设置到期时间，请先选择“设置到期时间”。"
    return 0
  fi
  if ! base_epoch="$(date -d "${current_expiry}" +%s 2>/dev/null)"; then
    err "当前到期时间记录无效，请使用“修改到期日期”重新设置。"
    return 1
  fi
  now_epoch="$(date +%s)"
  if [ "${base_epoch}" -lt "${now_epoch}" ]; then
    base_epoch="${now_epoch}"
  fi
  base_expiry="$(date -d "@${base_epoch}" '+%Y-%m-%d %H:%M:%S')"
  if ! new_expiry="$(auto_shutdown_add_month_expiry "${base_expiry}")"; then
    err "无法计算下一个月的到期时间。"
    return 1
  fi
  auto_shutdown_schedule_expiry "${new_expiry}"
}

option_auto_shutdown_modify_expiry() {
  local input=""

  prompt_read -p "新的到期时间（YYYY-MM-DD HH:MM，例如 2026-09-30 23:59）: " input
  [ -n "${input}" ] || { warn "已取消。"; return 0; }
  auto_shutdown_schedule_expiry "${input}"
}

option_auto_shutdown_view() {
  local expiry=""
  local expiry_epoch=""
  local timer_state="未运行"
  local timer_enabled="未启用"

  expiry="$(auto_shutdown_read_expiry)"
  if [ -z "${expiry}" ]; then
    warn "当前未设置 VPS 到期自动关机。"
    return 0
  fi
  if ! expiry_epoch="$(date -d "${expiry}" +%s 2>/dev/null)"; then
    err "到期时间记录无效: ${expiry}"
    return 1
  fi

  if have_cmd systemctl; then
    timer_state="$(systemctl is-active "${AUTO_SHUTDOWN_TIMER_UNIT}" 2>/dev/null || true)"
    timer_enabled="$(systemctl is-enabled "${AUTO_SHUTDOWN_TIMER_UNIT}" 2>/dev/null || true)"
    timer_state="${timer_state:-未运行}"
    timer_enabled="${timer_enabled:-未启用}"
  fi

  say "VPS 到期自动关机"
  say "--------------------------------------------------"
  say "到期时间: ${expiry}"
  say "定时器状态: ${timer_state}"
  say "开机启动: ${timer_enabled}"
  auto_shutdown_print_remaining "${expiry_epoch}"
  say "--------------------------------------------------"
}

option_auto_shutdown_cancel() {
  local root_cmd=""
  local expiry=""

  expiry="$(auto_shutdown_read_expiry)"
  if [ -z "${expiry}" ] && [ ! -e "${AUTO_SHUTDOWN_SERVICE_FILE}" ] && [ ! -e "${AUTO_SHUTDOWN_TIMER_FILE}" ]; then
    warn "当前没有 VPS 到期自动关机计划。"
    return 0
  fi
  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能取消 VPS 到期自动关机。"
    return 1
  fi

  if auto_shutdown_systemd_ready >/dev/null 2>&1; then
    auto_shutdown_systemctl "${root_cmd}" disable --now "${AUTO_SHUTDOWN_TIMER_UNIT}" >/dev/null 2>&1 || true
  fi

  if [ -n "${root_cmd}" ]; then
    ${root_cmd} rm -f "${AUTO_SHUTDOWN_EXPIRY_FILE}" "${AUTO_SHUTDOWN_SERVICE_FILE}" "${AUTO_SHUTDOWN_TIMER_FILE}"
    ${root_cmd} rmdir "${AUTO_SHUTDOWN_DIR}" >/dev/null 2>&1 || true
  else
    rm -f "${AUTO_SHUTDOWN_EXPIRY_FILE}" "${AUTO_SHUTDOWN_SERVICE_FILE}" "${AUTO_SHUTDOWN_TIMER_FILE}"
    rmdir "${AUTO_SHUTDOWN_DIR}" >/dev/null 2>&1 || true
  fi
  if auto_shutdown_systemd_ready >/dev/null 2>&1; then
    auto_shutdown_systemctl "${root_cmd}" daemon-reload >/dev/null 2>&1 || true
  fi
  ok "已取消 VPS 到期自动关机。"
}

run_dd_reinstall_system() {
  local root_cmd=""
  local distro="$1"
  local version="$2"
  local root_pass=""
  local tmp_file=""
  local reinstall_url="https://raw.githubusercontent.com/bin456789/reinstall/main/reinstall.sh"
  local image_url=""
  local disk_source=""
  local disk_name=""
  local disk_size=""
  local reinstall_rc=0
  local reboot_choice=""
  local -a reinstall_args=()

  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能执行 DD 重装。"
    return 1
  fi

  if [ "${distro}" = "windows" ] && [ "${version}" = "10" ]; then
    root_pass="Teddysun.com"
  else
    prompt_secret -p "新系统 root/管理员密码: " root_pass
  fi
  printf '\n'
  if [ -z "${root_pass}" ]; then
    warn "密码不能为空。"
    return 0
  fi

  if [ "${distro}" = "windows" ] && [ "${version}" = "11" ]; then
    disk_source="$(findmnt -n -o SOURCE / 2>/dev/null || true)"
    disk_name="$(lsblk -ndo PKNAME "${disk_source}" 2>/dev/null | head -n 1 || true)"
    while [ -n "${disk_name}" ]; do
      local parent_name=""
      parent_name="$(lsblk -ndo PKNAME "/dev/${disk_name}" 2>/dev/null | head -n 1 || true)"
      if [ -z "${parent_name}" ]; then
        break
      fi
      disk_name="${parent_name}"
    done
    if [ -n "${disk_name}" ]; then
      disk_size="$(lsblk -bndo SIZE "/dev/${disk_name}" 2>/dev/null || true)"
    fi
    if [ -n "${disk_size}" ] && [ "${disk_size}" -lt $((25 * 1024 * 1024 * 1024)) ]; then
      err "Windows 11 安装需要至少约 25 GiB 磁盘；当前只有 $((disk_size / 1024 / 1024 / 1024)) GiB。"
      err "20 GiB 机器请选择 Windows 10（LTSC DD 镜像）。"
      return 1
    fi
  fi

  if [ "${distro}" = "windows" ] && [ "${version}" = "10" ]; then
    image_url="https://dl.lamp.sh/vhd/zh-cn_windows10_ltsc.xz"
    reinstall_args=(
      dd
      --img "${image_url}"
      --username administrator
      --password "${root_pass}"
      --rdp-port 3389
    )
    warn "Windows 10 使用中文 LTSC raw 镜像，适配 20 GiB 磁盘；最终管理员密码为 Teddysun.com。"
  elif [ "${distro}" = "windows" ]; then
    reinstall_args=(
      windows
      --image-name "Windows 11 Pro"
      --lang zh-cn
      --username administrator
      --password "${root_pass}"
      --rdp-port 3389
    )
  else
    case "${distro}" in
      debian|ubuntu|centos|alma|rocky|almalinux|fedora)
        reinstall_args=("${distro}" "${version}" --username root --password "${root_pass}")
        ;;
      *)
        err "暂不支持的系统类型: ${distro}"
        return 1
        ;;
    esac
  fi

  tmp_file="$(mktemp)"
  local dl_ok=0
  if have_cmd curl; then
    if curl -fsSL --retry 3 --connect-timeout 10 \
      "${reinstall_url}?ts=$(date +%s)" -o "${tmp_file}"; then
      dl_ok=1
    fi
  elif have_cmd wget; then
    if wget --tries=3 --timeout=20 -qO "${tmp_file}" \
      "${reinstall_url}?ts=$(date +%s)"; then
      dl_ok=1
    fi
  else
    err "需要 curl 或 wget 其中一个命令。"
    rm -f "${tmp_file}"
    return 1
  fi

  if [ "${dl_ok}" -ne 1 ] || [ ! -s "${tmp_file}" ] || ! bash -n "${tmp_file}" >/dev/null 2>&1; then
    rm -f "${tmp_file}"
    err "DD 重装脚本下载或语法校验失败，已停止执行。"
    return 1
  fi

  chmod +x "${tmp_file}"
  warn "即将开始 DD 重装到 ${distro} ${version}，当前会话可能很快断开。"
  if [ -n "${root_cmd}" ]; then
    run_with_tty "${root_cmd}" bash "${tmp_file}" "${reinstall_args[@]}" || reinstall_rc=$?
  else
    run_with_tty bash "${tmp_file}" "${reinstall_args[@]}" || reinstall_rc=$?
  fi
  rm -f "${tmp_file}"
  if [ "${reinstall_rc}" -ne 0 ]; then
    err "DD 重装脚本执行失败（退出码 ${reinstall_rc}），不会自动重启。"
    return "${reinstall_rc}"
  fi

  printf '\n'
  warn "DD 重装引导已准备完成。"
  prompt_read -p "按回车重启系统并开始 DD（输入 n 取消）: " reboot_choice
  case "${reboot_choice}" in
    n|N)
      warn "已取消重启，DD 引导仍保留；可稍后手动重启继续。"
      return 0
      ;;
  esac
  warn "正在重启系统，当前 SSH 会话将断开..."
  if [ -n "${root_cmd}" ]; then
    ${root_cmd} reboot
  else
    reboot
  fi
}

dd_reinstall_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "DD 重装系统（危险）"
    print_divider
    say "警告："
    say "- 会覆盖当前系统"
    say "- 会中断当前 SSH 会话"
    say "- 可能自动重启"
    say "- 当前数据可能不可恢复"
    print_divider
    menu_item "1" "Debian 12"
    menu_item "2" "Debian 13"
    menu_item "3" "Ubuntu 22.04"
    menu_item "4" "Ubuntu 24.04"
    menu_item "5" "Windows 10"
    menu_item "6" "Windows 11"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择 [0 返回]: " choice || return 0
    printf '\n'
    case "${choice:-0}" in
      1) run_dd_reinstall_system "debian" "12" || true ;;
      2) run_dd_reinstall_system "debian" "13" || true ;;
      3) run_dd_reinstall_system "ubuntu" "22.04" || true ;;
      4) run_dd_reinstall_system "ubuntu" "24.04" || true ;;
      5) run_dd_reinstall_system "windows" "10" || true ;;
      6) run_dd_reinstall_system "windows" "11" || true ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。" ;;
    esac
    pause
  done
}

apply_password_mode() {
  local password_auth="$1"
  local kbd_auth="$2"
  local challenge_auth="$3"
  local permit_root="$4"
  local root_cmd=""
  local tmp_script=""

  if ! root_cmd="$(sudo_prefix)"; then
    err "需要 root 或 sudo 权限才能修改 SSH 服务配置。"
    return 1
  fi

  tmp_script="$(mktemp)"
  cat > "${tmp_script}" <<EOF
set -e
CONFIG="/etc/ssh/sshd_config"
# OpenSSH uses the first value it encounters for most settings.  Ubuntu's
# cloud-init drop-in commonly enables PasswordAuthentication in
# 50-cloud-init.conf, so a 99-* file cannot override it.
MANAGED_FILE="/etc/ssh/sshd_config.d/00-vps-ssh-key-menu.conf"
LEGACY_MANAGED_FILE="/etc/ssh/sshd_config.d/99-vps-ssh-key-menu.conf"
USE_INCLUDE=0

if grep -Eq '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\\.d/\\*\\.conf' "\${CONFIG}" 2>/dev/null; then
  USE_INCLUDE=1
fi

backup_file() {
  if [ -f "\$1" ]; then
    cp "\$1" "\$1.bak.\$(date +%F-%H%M%S)"
  fi
}

if [ "\${USE_INCLUDE}" = "1" ]; then
  mkdir -p /etc/ssh/sshd_config.d
  backup_file "\${MANAGED_FILE}"
  if [ -f "\${LEGACY_MANAGED_FILE}" ]; then
    backup_file "\${LEGACY_MANAGED_FILE}"
    rm -f "\${LEGACY_MANAGED_FILE}"
  fi
  cat > "\${MANAGED_FILE}" <<'CONF'
# Managed by ${SCRIPT_NAME}
PubkeyAuthentication yes
PasswordAuthentication ${password_auth}
KbdInteractiveAuthentication ${kbd_auth}
ChallengeResponseAuthentication ${challenge_auth}
PermitRootLogin ${permit_root}
CONF
else
  backup_file "\${CONFIG}"
  TMP="\$(mktemp)"
  awk '
    BEGIN {skip=0}
    \$0 == "${MARK_BEGIN}" {skip=1; next}
    \$0 == "${MARK_END}" {skip=0; next}
    !skip {print}
  ' "\${CONFIG}" > "\${TMP}"
  cat >> "\${TMP}" <<'CONF'
${MARK_BEGIN}
PubkeyAuthentication yes
PasswordAuthentication ${password_auth}
KbdInteractiveAuthentication ${kbd_auth}
ChallengeResponseAuthentication ${challenge_auth}
PermitRootLogin ${permit_root}
${MARK_END}
CONF
  mv "\${TMP}" "\${CONFIG}"
fi

if command -v sshd >/dev/null 2>&1; then
  sshd -t
elif [ -x /usr/sbin/sshd ]; then
  /usr/sbin/sshd -t
fi

systemctl restart sshd 2>/dev/null || systemctl restart ssh 2>/dev/null || service sshd restart 2>/dev/null || service ssh restart 2>/dev/null
EOF

  if [ -n "${root_cmd}" ]; then
    ${root_cmd} bash "${tmp_script}"
  else
    bash "${tmp_script}"
  fi

  rm -f "${tmp_script}"
}

# ============================================================================
# SSH Login Telegram Notification Module (PAM-based, commercial-grade)
# ============================================================================

ssh_tg_run_priv() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
    return $?
  fi

  local probe_dir=""
  probe_dir="$(dirname "${SSH_TG_CONF_FILE}")"
  if [ -w "${probe_dir}" ] 2>/dev/null || [ -w "$(dirname "${probe_dir}")" ] 2>/dev/null; then
    if [ "${SSH_TG_PAM_FILE}" != "/etc/pam.d/sshd" ]; then
      "$@"
      return $?
    fi
  fi

  run_root "$@"
}

ssh_tg_quote_env() {
  local val="$1"
  val="${val//\'/\'\"\'\"\'}"
  printf "'%s'" "${val}"
}

ssh_tg_html_escape() {
  printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

ssh_tg_mask_token() {
  local token="${1:-}"
  local len="${#token}"
  if [ -z "${token}" ]; then
    printf '未配置'
    return 0
  fi
  if [ "${len}" -le 12 ]; then
    printf '****'
    return 0
  fi
  local prefix="${token%%:*}"
  local suffix="${token: -4}"
  if [ "${prefix}" != "${token}" ] && [ -n "${prefix}" ]; then
    printf '%s:****...%s' "${prefix}" "${suffix}"
  else
    printf '%s****%s' "${token:0:4}" "${suffix}"
  fi
}

ssh_tg_is_valid_token() {
  local token="${1:-}"
  printf '%s' "${token}" | grep -Eq '^[0-9]{5,}:[A-Za-z0-9_-]{20,}$'
}

ssh_tg_is_valid_chat_id() {
  local chat_id="${1:-}"
  printf '%s' "${chat_id}" | grep -Eq '^-?[0-9]+$'
}

ssh_tg_is_valid_thread_id() {
  local thread_id="${1:-}"
  [ -z "${thread_id}" ] && return 0
  printf '%s' "${thread_id}" | grep -Eq '^[0-9]+$'
}

ssh_tg_is_valid_api_base() {
  local base="${1:-}"
  printf '%s' "${base}" | grep -Eq '^https?://[^[:space:]]+$'
}

ssh_tg_normalize_api_base() {
  local base="${1:-${SSH_TG_DEFAULT_API_BASE}}"
  base="${base%/}"
  printf '%s' "${base}"
}

ssh_tg_parse_cooldown_seconds() {
  local raw="${1:-}"
  raw="$(printf '%s' "${raw}" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
  if [ -z "${raw}" ]; then
    return 1
  fi
  if printf '%s' "${raw}" | grep -Eq '^[0-9]+$'; then
    printf '%s' "$((10#${raw}))"
    return 0
  fi
  if printf '%s' "${raw}" | grep -Eq '^[0-9]+s$'; then
    raw="${raw%s}"
    printf '%s' "$((10#${raw}))"
    return 0
  fi
  if printf '%s' "${raw}" | grep -Eq '^[0-9]+m$'; then
    raw="${raw%m}"
    printf '%s' "$((10#${raw} * 60))"
    return 0
  fi
  if printf '%s' "${raw}" | grep -Eq '^[0-9]+h$'; then
    raw="${raw%h}"
    printf '%s' "$((10#${raw} * 3600))"
    return 0
  fi
  return 1
}

ssh_tg_format_cooldown() {
  local sec="${1:-0}"
  if ! printf '%s' "${sec}" | grep -Eq '^[0-9]+$' || [ "${sec}" -le 0 ]; then
    printf '不限制 (每次登录都发送)'
    return 0
  fi
  if [ $((sec % 3600)) -eq 0 ]; then
    printf '同 IP %s 小时 (%ss)' "$((sec / 3600))" "${sec}"
  elif [ $((sec % 60)) -eq 0 ]; then
    printf '同 IP %s 分钟 (%ss)' "$((sec / 60))" "${sec}"
  else
    printf '同 IP %s 秒' "${sec}"
  fi
}

ssh_tg_normalize_list() {
  printf '%s' "${1:-}" | tr ',;' '  ' | awk '{for(i=1;i<=NF;i++) printf "%s%s", (i>1?",":""), $i}'
}

ssh_tg_detect_public_ip() {
  local ip=""
  if have_cmd curl; then
    ip="$(curl -4 -fsS --connect-timeout 3 --max-time 4 https://api.ipify.org 2>/dev/null | tr -d '[:space:]' || true)"
    if [ -z "${ip}" ]; then
      ip="$(curl -4 -fsS --connect-timeout 3 --max-time 4 https://icanhazip.com 2>/dev/null | tr -d '[:space:]' || true)"
    fi
    if [ -z "${ip}" ]; then
      ip="$(curl -6 -fsS --connect-timeout 3 --max-time 4 https://api64.ipify.org 2>/dev/null | tr -d '[:space:]' || true)"
    fi
  fi
  if [ -z "${ip}" ]; then
    ip="$(get_primary_ip)"
  fi
  printf '%s' "${ip:-unknown}"
}

ssh_tg_pam_is_enabled() {
  [ -r "${SSH_TG_PAM_FILE}" ] && grep -Fqs "${SSH_TG_PAM_BEGIN}" "${SSH_TG_PAM_FILE}"
}

ssh_tg_legacy_pam_exists() {
  [ -r "${SSH_TG_PAM_FILE}" ] && grep -Eq 'pam_exec\.so.*/usr/local/bin/ssh-login-tg\.sh' "${SSH_TG_PAM_FILE}"
}

ssh_tg_load_config() {
  SSH_TG_CFG_ENABLED="0"
  SSH_TG_CFG_TOKEN=""
  SSH_TG_CFG_CHAT_ID=""
  SSH_TG_CFG_THREAD_ID=""
  SSH_TG_CFG_NODE_LABEL=""
  SSH_TG_CFG_VPS_IP=""
  SSH_TG_CFG_COOLDOWN_SEC="${SSH_TG_DEFAULT_COOLDOWN}"
  SSH_TG_CFG_GEOIP="1"
  SSH_TG_CFG_NOTIFY_LOGOUT="0"
  SSH_TG_CFG_IGNORE_IPS=""
  SSH_TG_CFG_IGNORE_USERS=""
  SSH_TG_CFG_API_BASE="${SSH_TG_DEFAULT_API_BASE}"

  local content=""
  if [ -r "${SSH_TG_CONF_FILE}" ]; then
    content="$(cat "${SSH_TG_CONF_FILE}" 2>/dev/null || true)"
  elif [ -f "${SSH_TG_CONF_FILE}" ] || ssh_tg_run_priv test -f "${SSH_TG_CONF_FILE}" 2>/dev/null; then
    content="$(ssh_tg_run_priv cat "${SSH_TG_CONF_FILE}" 2>/dev/null || true)"
  else
    return 1
  fi

  [ -n "${content}" ] || return 1

  eval "$(
    TG_ENABLED="0"
    TG_TOKEN=""
    TG_CHAT_ID=""
    TG_THREAD_ID=""
    TG_NODE_LABEL=""
    TG_VPS_IP=""
    TG_COOLDOWN_SEC="${SSH_TG_DEFAULT_COOLDOWN}"
    TG_GEOIP="1"
    TG_NOTIFY_LOGOUT="0"
    TG_IGNORE_IPS=""
    TG_IGNORE_USERS=""
    TG_API_BASE="${SSH_TG_DEFAULT_API_BASE}"
    eval "${content}" 2>/dev/null || true
    printf 'SSH_TG_CFG_ENABLED=%s\n' "$(ssh_tg_quote_env "${TG_ENABLED}")"
    printf 'SSH_TG_CFG_TOKEN=%s\n' "$(ssh_tg_quote_env "${TG_TOKEN}")"
    printf 'SSH_TG_CFG_CHAT_ID=%s\n' "$(ssh_tg_quote_env "${TG_CHAT_ID}")"
    printf 'SSH_TG_CFG_THREAD_ID=%s\n' "$(ssh_tg_quote_env "${TG_THREAD_ID}")"
    printf 'SSH_TG_CFG_NODE_LABEL=%s\n' "$(ssh_tg_quote_env "${TG_NODE_LABEL}")"
    printf 'SSH_TG_CFG_VPS_IP=%s\n' "$(ssh_tg_quote_env "${TG_VPS_IP}")"
    printf 'SSH_TG_CFG_COOLDOWN_SEC=%s\n' "$(ssh_tg_quote_env "${TG_COOLDOWN_SEC}")"
    printf 'SSH_TG_CFG_GEOIP=%s\n' "$(ssh_tg_quote_env "${TG_GEOIP}")"
    printf 'SSH_TG_CFG_NOTIFY_LOGOUT=%s\n' "$(ssh_tg_quote_env "${TG_NOTIFY_LOGOUT}")"
    printf 'SSH_TG_CFG_IGNORE_IPS=%s\n' "$(ssh_tg_quote_env "${TG_IGNORE_IPS}")"
    printf 'SSH_TG_CFG_IGNORE_USERS=%s\n' "$(ssh_tg_quote_env "${TG_IGNORE_USERS}")"
    printf 'SSH_TG_CFG_API_BASE=%s\n' "$(ssh_tg_quote_env "${TG_API_BASE}")"
  )"
  return 0
}

get_ssh_tg_summary() {
  if [ ! -e "${SSH_TG_CONF_FILE}" ] && ! [ -x "${SSH_TG_HOOK_SCRIPT}" ]; then
    if ssh_tg_legacy_pam_exists; then
      printf '检测到旧版脚本 (未托管)'
    else
      printf '未配置'
    fi
    return 0
  fi

  local enabled="0"
  local cooldown="${SSH_TG_DEFAULT_COOLDOWN}"
  if [ -r "${SSH_TG_CONF_FILE}" ]; then
    enabled="$(
      TG_ENABLED="0"
      # shellcheck disable=SC1090
      . "${SSH_TG_CONF_FILE}" 2>/dev/null || true
      printf '%s' "${TG_ENABLED}"
    )"
    cooldown="$(
      TG_COOLDOWN_SEC="${SSH_TG_DEFAULT_COOLDOWN}"
      # shellcheck disable=SC1090
      . "${SSH_TG_CONF_FILE}" 2>/dev/null || true
      printf '%s' "${TG_COOLDOWN_SEC}"
    )"
  elif ssh_tg_pam_is_enabled; then
    enabled="1"
  fi

  if ssh_tg_pam_is_enabled && [ "${enabled}" = "1" ]; then
    if [ "${cooldown}" -gt 0 ] 2>/dev/null && [ $((cooldown % 60)) -eq 0 ]; then
      printf '已启用 (同 IP %s 分钟去重)' "$((cooldown / 60))"
    elif [ "${cooldown}" -gt 0 ] 2>/dev/null; then
      printf '已启用 (同 IP %ss 去重)' "${cooldown}"
    else
      printf '已启用 (无去重冷却)'
    fi
  elif [ -e "${SSH_TG_CONF_FILE}" ] || [ -x "${SSH_TG_HOOK_SCRIPT}" ]; then
    printf '已暂停 (配置已保留)'
  else
    printf '未完整安装'
  fi
}

ssh_tg_json_is_ok() {
  printf '%s' "$1" | grep -Eq '"ok"[[:space:]]*:[[:space:]]*true'
}

ssh_tg_json_extract_string_field() {
  local json="$1"
  local key="$2"
  local out=""
  if have_cmd python3; then
    out="$(python3 -c '
import json, sys
try:
    data = json.loads(sys.argv[1])
except Exception:
    sys.exit(1)
key = sys.argv[2]
val = data.get(key)
if val is None and isinstance(data.get("result"), dict):
    val = data["result"].get(key)
if val is None:
    sys.exit(1)
print(val)
' "${json}" "${key}" 2>/dev/null || true)"
    if [ -n "${out}" ]; then
      printf '%s\n' "${out}"
      return 0
    fi
  fi
  printf '%s' "${json}" | sed -n "s/.*\"${key}\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | head -n 1
}

ssh_tg_explain_api_error() {
  local raw="${1:-}"
  local desc=""
  desc="$(ssh_tg_json_extract_string_field "${raw}" "description" || true)"
  case "${raw}${desc}" in
    *"Unauthorized"*|*"Not Found"*)
      printf 'Bot Token 无效或格式错误，请回到 @BotFather 重新核对 Token。'
      ;;
    *"chat not found"*|*"USER_ID_INVALID"*)
      printf '找不到目标 Chat ID：请先在 Telegram 里打开你的 Bot 点击 Start（或把 Bot 拉入群组并发送一条消息），再核对 Chat ID。'
      ;;
    *"bot was blocked by the user"*)
      printf '你已拉黑/停用该 Bot，请在 Telegram 中解除屏蔽并点击 Start。'
      ;;
    *"bot can't initiate conversation"*)
      printf 'Bot 无法主动发起私聊：请先给该 Bot 发送一次 /start。'
      ;;
    *"message thread not found"*)
      printf '话题 ID (message_thread_id) 不存在，请检查超级群组话题 ID 或留空。'
      ;;
    *"group chat was upgraded to a supergroup"*)
      printf '该群组已升级为超级群组，Chat ID 已变更为 -100 开头的新 ID，请重新获取。'
      ;;
    *"Could not resolve"*|*"Failed to connect"*|*"timed out"*|*"Connection timed out"*|*"curl:"*)
      printf '当前 VPS 无法直连 Telegram API，请检查网络或在配置中填写 Telegram API 反代地址。'
      ;;
    *)
      if [ -n "${desc}" ]; then
        printf 'Telegram API 返回错误: %s' "${desc}"
      elif [ -n "${raw}" ]; then
        printf '请求失败: %s' "${raw:0:180}"
      else
        printf '请求无响应，请检查 VPS 网络或 Telegram API 连通性。'
      fi
      ;;
  esac
}

ssh_tg_parse_getupdates_chats() {
  local json="$1"
  local out=""
  if have_cmd python3 && python3 -c 'import json' >/dev/null 2>&1; then
    out="$(python3 -c '
import json, sys
try:
    data = json.loads(sys.argv[1])
except Exception:
    sys.exit(0)
if not data.get("ok"):
    sys.exit(0)
seen = {}
order = []
for upd in data.get("result") or []:
    if not isinstance(upd, dict):
        continue
    for k in ("message", "edited_message", "channel_post", "edited_channel_post", "my_chat_member", "chat_member"):
        obj = upd.get(k)
        if isinstance(obj, dict) and isinstance(obj.get("chat"), dict):
            chat = obj["chat"]
            cid = str(chat.get("id", "")).strip()
            if not cid:
                continue
            ctype = str(chat.get("type", "unknown"))
            title = str(chat.get("title") or "").strip()
            first = str(chat.get("first_name") or "").strip()
            last = str(chat.get("last_name") or "").strip()
            uname = str(chat.get("username") or "").strip()
            name = title or (" ".join(x for x in (first, last) if x))
            if uname:
                label = f"{name} (@{uname})" if name else f"@{uname}"
            else:
                label = name or "未命名会话"
            label = label.replace("\t", " ").replace("\n", " ")
            if cid not in seen:
                order.append(cid)
            seen[cid] = (ctype, label)
for cid in order:
    ctype, label = seen[cid]
    print(f"{cid}\t{ctype}\t{label}")
' "${json}" 2>/dev/null || true)"
    printf '%s\n' "${out}" | awk 'NF'
    return 0
  fi

  printf '%s' "${json}" | awk '
    {
      s = $0
      while (match(s, /"chat"[[:space:]]*:[[:space:]]*\{[^}]*\}/)) {
        blk = substr(s, RSTART, RLENGTH)
        s = substr(s, RSTART + RLENGTH)
        cid = ""; ctype = "unknown"; title = ""; first = ""; uname = ""
        if (match(blk, /"id"[[:space:]]*:[[:space:]]*-?[0-9]+/)) {
          cid = substr(blk, RSTART, RLENGTH)
          sub(/.*"id"[[:space:]]*:[[:space:]]*/, "", cid)
        }
        if (match(blk, /"type"[[:space:]]*:[[:space:]]*"[^"]*"/)) {
          ctype = substr(blk, RSTART, RLENGTH)
          sub(/.*"type"[[:space:]]*:[[:space:]]*"/, "", ctype)
          sub(/"$/, "", ctype)
        }
        if (match(blk, /"title"[[:space:]]*:[[:space:]]*"[^"]*"/)) {
          title = substr(blk, RSTART, RLENGTH)
          sub(/.*"title"[[:space:]]*:[[:space:]]*"/, "", title)
          sub(/"$/, "", title)
        }
        if (match(blk, /"first_name"[[:space:]]*:[[:space:]]*"[^"]*"/)) {
          first = substr(blk, RSTART, RLENGTH)
          sub(/.*"first_name"[[:space:]]*:[[:space:]]*"/, "", first)
          sub(/"$/, "", first)
        }
        if (match(blk, /"username"[[:space:]]*:[[:space:]]*"[^"]*"/)) {
          uname = substr(blk, RSTART, RLENGTH)
          sub(/.*"username"[[:space:]]*:[[:space:]]*"/, "", uname)
          sub(/"$/, "", uname)
        }
        if (cid != "" && !seen[cid]++) {
          label = (title != "" ? title : first)
          if (uname != "") {
            label = (label != "" ? label " (@" uname ")" : "@" uname)
          }
          if (label == "") label = "未命名会话"
          printf "%s\t%s\t%s\n", cid, ctype, label
        }
      }
    }
  '
}

ssh_tg_chat_type_cn() {
  case "$1" in
    private) printf '私聊' ;;
    group) printf '群组' ;;
    supergroup) printf '超级群组' ;;
    channel) printf '频道' ;;
    *) printf '%s' "${1:-未知}" ;;
  esac
}

ssh_tg_write_config() {
  local enabled="$1"
  local token="$2"
  local chat_id="$3"
  local thread_id="$4"
  local node_label="$5"
  local vps_ip="$6"
  local cooldown_sec="$7"
  local geoip="$8"
  local notify_logout="$9"
  local ignore_ips="${10}"
  local ignore_users="${11}"
  local api_base="${12}"

  local tmp_cfg=""
  tmp_cfg="$(mktemp)"
  chmod 600 "${tmp_cfg}"
  {
    printf '# Managed by TaoBox (SSH Login Telegram Notification)\n'
    printf 'TG_ENABLED=%s\n' "$(ssh_tg_quote_env "${enabled}")"
    printf 'TG_TOKEN=%s\n' "$(ssh_tg_quote_env "${token}")"
    printf 'TG_CHAT_ID=%s\n' "$(ssh_tg_quote_env "${chat_id}")"
    printf 'TG_THREAD_ID=%s\n' "$(ssh_tg_quote_env "${thread_id}")"
    printf 'TG_NODE_LABEL=%s\n' "$(ssh_tg_quote_env "${node_label}")"
    printf 'TG_VPS_IP=%s\n' "$(ssh_tg_quote_env "${vps_ip}")"
    printf 'TG_COOLDOWN_SEC=%s\n' "$(ssh_tg_quote_env "${cooldown_sec}")"
    printf 'TG_GEOIP=%s\n' "$(ssh_tg_quote_env "${geoip}")"
    printf 'TG_NOTIFY_LOGOUT=%s\n' "$(ssh_tg_quote_env "${notify_logout}")"
    printf 'TG_IGNORE_IPS=%s\n' "$(ssh_tg_quote_env "${ignore_ips}")"
    printf 'TG_IGNORE_USERS=%s\n' "$(ssh_tg_quote_env "${ignore_users}")"
    printf 'TG_API_BASE=%s\n' "$(ssh_tg_quote_env "$(ssh_tg_normalize_api_base "${api_base}")")"
  } > "${tmp_cfg}"

  ssh_tg_run_priv mkdir -p "${SSH_TG_CONF_DIR}"
  ssh_tg_run_priv chmod 700 "${SSH_TG_CONF_DIR}"
  ssh_tg_run_priv cp "${tmp_cfg}" "${SSH_TG_CONF_FILE}"
  ssh_tg_run_priv chmod 600 "${SSH_TG_CONF_FILE}"
  rm -f "${tmp_cfg}"
}

ssh_tg_install_scripts() {
  local tmp_hook=""
  local tmp_send=""
  tmp_hook="$(mktemp)"
  tmp_send="$(mktemp)"

  cat > "${tmp_hook}" <<EOF
#!/usr/bin/env bash
# Managed by TaoBox (SSH Login Telegram PAM Hook)
# Never block or fail SSH login under any circumstance.

CONF_FILE=$(ssh_tg_quote_env "${SSH_TG_CONF_FILE}")
SEND_SCRIPT=$(ssh_tg_quote_env "${SSH_TG_SEND_SCRIPT}")

[ -r "\${CONF_FILE}" ] || exit 0
[ -x "\${SEND_SCRIPT}" ] || exit 0

case "\${PAM_SERVICE:-}" in
  sshd|ssh|sshd-*) ;;
  *) exit 0 ;;
esac

[ -n "\${PAM_RHOST:-}" ] || exit 0

TG_ENABLED="0"
TG_NOTIFY_LOGOUT="0"
# shellcheck disable=SC1090
. "\${CONF_FILE}" 2>/dev/null || exit 0
[ "\${TG_ENABLED}" = "1" ] || exit 0

case "\${PAM_TYPE:-}" in
  open_session) ;;
  close_session)
    [ "\${TG_NOTIFY_LOGOUT}" = "1" ] || exit 0
    ;;
  *) exit 0 ;;
esac

NOW_EPOCH="\${TAOBOX_SSH_TG_NOW_EPOCH:-\$(date +%s)}"
NOW_STR="\${TAOBOX_SSH_TG_NOW_STR:-\$(date '+%Y-%m-%d %H:%M:%S %Z')}"

if [ "\${TAOBOX_SSH_TG_SYNC:-0}" = "1" ]; then
  "\${SEND_SCRIPT}" "\${PAM_TYPE}" "\${PAM_USER:-unknown}" "\${PAM_RHOST}" "\${PAM_TTY:-unknown}" "\${PAM_SERVICE:-sshd}" "\${NOW_EPOCH}" "\${NOW_STR}" >/dev/null 2>&1 || true
  exit 0
fi

if command -v setsid >/dev/null 2>&1; then
  setsid "\${SEND_SCRIPT}" "\${PAM_TYPE}" "\${PAM_USER:-unknown}" "\${PAM_RHOST}" "\${PAM_TTY:-unknown}" "\${PAM_SERVICE:-sshd}" "\${NOW_EPOCH}" "\${NOW_STR}" </dev/null >/dev/null 2>&1 &
else
  nohup "\${SEND_SCRIPT}" "\${PAM_TYPE}" "\${PAM_USER:-unknown}" "\${PAM_RHOST}" "\${PAM_TTY:-unknown}" "\${PAM_SERVICE:-sshd}" "\${NOW_EPOCH}" "\${NOW_STR}" </dev/null >/dev/null 2>&1 &
fi
exit 0
EOF

  cat > "${tmp_send}" <<EOF
#!/usr/bin/env bash
# Managed by TaoBox (SSH Login Telegram Sender)

CONF_FILE=$(ssh_tg_quote_env "${SSH_TG_CONF_FILE}")
STATE_DIR=$(ssh_tg_quote_env "${SSH_TG_STATE_DIR}")
LOG_FILE=$(ssh_tg_quote_env "${SSH_TG_LOG_FILE}")

log_line() {
  local msg="\$1"
  mkdir -p "\$(dirname "\${LOG_FILE}")" 2>/dev/null || return 0
  printf '%s %s\n' "\$(date '+%Y-%m-%d %H:%M:%S')" "\${msg}" >> "\${LOG_FILE}" 2>/dev/null || true
  local lines=""
  lines="\$(wc -l < "\${LOG_FILE}" 2>/dev/null || echo 0)"
  if [ "\${lines}" -gt 600 ] 2>/dev/null; then
    local tmp_log="\${LOG_FILE}.tmp.\$\$"
    tail -n 500 "\${LOG_FILE}" > "\${tmp_log}" 2>/dev/null && mv -f "\${tmp_log}" "\${LOG_FILE}" 2>/dev/null || rm -f "\${tmp_log}" 2>/dev/null
  fi
}

html_escape() {
  printf '%s' "\$1" | sed -e 's/&/\\&amp;/g' -e 's/</\\&lt;/g' -e 's/>/\\&gt;/g'
}

list_contains() {
  local needle="\$1"
  local csv="\$2"
  local item=""
  [ -n "\${needle}" ] && [ -n "\${csv}" ] || return 1
  local old_ifs="\${IFS}"
  IFS=', '
  for item in \${csv}; do
    if [ -n "\${item}" ] && [ "\${item}" = "\${needle}" ]; then
      IFS="\${old_ifs}"
      return 0
    fi
  done
  IFS="\${old_ifs}"
  return 1
}

is_private_ip() {
  case "\$1" in
    127.*|10.*|192.168.*|169.254.*|::1|fe80:*|fc*|fd*|localhost) return 0 ;;
    172.1[6-9].*|172.2[0-9].*|172.3[0-1].*) return 0 ;;
    *) return 1 ;;
  esac
}

lookup_geoip() {
  local ip="\$1"
  is_private_ip "\${ip}" && { printf '内网/本地'; return 0; }
  command -v curl >/dev/null 2>&1 || return 0
  local resp=""
  resp="\$(curl -fsS --connect-timeout 2 --max-time 2 "http://ip-api.com/line/\${ip}?fields=status,country,regionName,city,isp&lang=zh-CN" 2>/dev/null || true)"
  [ -n "\${resp}" ] || return 0
  local status="" country="" region="" city="" isp=""
  status="\$(printf '%s\n' "\${resp}" | sed -n '1p')"
  [ "\${status}" = "success" ] || return 0
  country="\$(printf '%s\n' "\${resp}" | sed -n '2p')"
  region="\$(printf '%s\n' "\${resp}" | sed -n '3p')"
  city="\$(printf '%s\n' "\${resp}" | sed -n '4p')"
  isp="\$(printf '%s\n' "\${resp}" | sed -n '5p')"
  local loc="\${country}"
  if [ -n "\${region}" ] && [ "\${region}" != "\${country}" ]; then
    loc="\${loc} \${region}"
  fi
  if [ -n "\${city}" ] && [ "\${city}" != "\${region}" ] && [ "\${city}" != "\${country}" ]; then
    loc="\${loc} \${city}"
  fi
  if [ -n "\${isp}" ]; then
    loc="\${loc} (\${isp})"
  fi
  printf '%s' "\${loc}"
}

MODE="pam"
if [ "\${1:-}" = "--test" ]; then
  MODE="test"
  shift
fi

EVENT_TYPE="\${1:-open_session}"
LOGIN_USER="\${2:-\${USER:-root}}"
SOURCE_IP="\${3:-127.0.0.1}"
LOGIN_TTY="\${4:-ssh}"
LOGIN_SERVICE="\${5:-sshd}"
NOW_EPOCH="\${6:-\${TAOBOX_SSH_TG_NOW_EPOCH:-\$(date +%s)}}"
NOW_STR="\${7:-\${TAOBOX_SSH_TG_NOW_STR:-\$(date '+%Y-%m-%d %H:%M:%S %Z')}}"

[ -r "\${CONF_FILE}" ] || {
  [ "\${MODE}" = "test" ] && printf '配置文件不存在或不可读: %s\n' "\${CONF_FILE}" >&2
  exit 1
}

TG_ENABLED="0"
TG_TOKEN=""
TG_CHAT_ID=""
TG_THREAD_ID=""
TG_NODE_LABEL=""
TG_VPS_IP=""
TG_COOLDOWN_SEC="1800"
TG_GEOIP="1"
TG_NOTIFY_LOGOUT="0"
TG_IGNORE_IPS=""
TG_IGNORE_USERS=""
TG_API_BASE="https://api.telegram.org"

# shellcheck disable=SC1090
. "\${CONF_FILE}" 2>/dev/null || exit 1

if [ "\${MODE}" != "test" ] && [ "\${TG_ENABLED}" != "1" ]; then
  exit 0
fi

if [ -z "\${TG_TOKEN}" ] || [ -z "\${TG_CHAT_ID}" ]; then
  log_line "[ERR] missing token or chat_id"
  [ "\${MODE}" = "test" ] && printf '配置缺少 Bot Token 或 Chat ID。\n' >&2
  exit 1
fi

if [ "\${MODE}" != "test" ]; then
  if list_contains "\${SOURCE_IP}" "\${TG_IGNORE_IPS}"; then
    log_line "[SKIP whitelist-ip] user=\${LOGIN_USER} ip=\${SOURCE_IP}"
    exit 0
  fi
  if list_contains "\${LOGIN_USER}" "\${TG_IGNORE_USERS}"; then
    log_line "[SKIP whitelist-user] user=\${LOGIN_USER} ip=\${SOURCE_IP}"
    exit 0
  fi
fi

mkdir -p "\${STATE_DIR}/cooldown" 2>/dev/null || true
chmod 700 "\${STATE_DIR}" "\${STATE_DIR}/cooldown" 2>/dev/null || true

LAST_LOGIN_FILE="\${STATE_DIR}/last_login.tsv"
PREV_EPOCH=""
PREV_TIME=""
PREV_IP=""
PREV_USER=""

if [ -r "\${LAST_LOGIN_FILE}" ]; then
  IFS=\$'\t' read -r PREV_EPOCH PREV_TIME PREV_IP PREV_USER < "\${LAST_LOGIN_FILE}" 2>/dev/null || true
fi

# Update VPS last SSH login record on real open_session (after reading previous record)
if [ "\${MODE}" != "test" ] && [ "\${EVENT_TYPE}" = "open_session" ]; then
  tmp_last="\${LAST_LOGIN_FILE}.tmp.\$\$"
  printf '%s\t%s\t%s\t%s\n' "\${NOW_EPOCH}" "\${NOW_STR}" "\${SOURCE_IP}" "\${LOGIN_USER}" > "\${tmp_last}" 2>/dev/null \
    && mv -f "\${tmp_last}" "\${LAST_LOGIN_FILE}" 2>/dev/null \
    || rm -f "\${tmp_last}" 2>/dev/null
fi

# Same-IP cooldown check for open_session
SAFE_IP_KEY="\$(printf '%s' "\${SOURCE_IP}" | tr -c 'A-Za-z0-9._-' '_')"
COOLDOWN_FILE="\${STATE_DIR}/cooldown/ip_\${SAFE_IP_KEY}.ts"
if [ "\${MODE}" != "test" ] && [ "\${EVENT_TYPE}" = "open_session" ] && [ "\${TG_COOLDOWN_SEC:-0}" -gt 0 ] 2>/dev/null; then
  if [ -r "\${COOLDOWN_FILE}" ]; then
    LAST_SENT_EPOCH="\$(cat "\${COOLDOWN_FILE}" 2>/dev/null || echo 0)"
    if printf '%s' "\${LAST_SENT_EPOCH}" | grep -Eq '^[0-9]+$'; then
      ELAPSED=\$((NOW_EPOCH - LAST_SENT_EPOCH))
      if [ "\${ELAPSED}" -ge 0 ] && [ "\${ELAPSED}" -lt "\${TG_COOLDOWN_SEC}" ]; then
        log_line "[SKIP cooldown] user=\${LOGIN_USER} ip=\${SOURCE_IP} elapsed=\${ELAPSED}s/\${TG_COOLDOWN_SEC}s"
        exit 0
      fi
    fi
  fi
fi

HOST_NAME="\$(hostname 2>/dev/null || echo unknown)"
NODE_DISPLAY="\${TG_NODE_LABEL:-\${HOST_NAME}}"
if [ "\${NODE_DISPLAY}" != "\${HOST_NAME}" ]; then
  NODE_DISPLAY="\${NODE_DISPLAY} (\${HOST_NAME})"
fi
VPS_IP_DISPLAY="\${TG_VPS_IP:-unknown}"

GEO_TEXT=""
if [ "\${TG_GEOIP}" = "1" ]; then
  GEO_TEXT="\$(lookup_geoip "\${SOURCE_IP}" || true)"
fi

if [ -n "\${PREV_TIME}" ] && [ -n "\${PREV_IP}" ]; then
  PREV_LINE="\$(html_escape "\${PREV_TIME}") | <code>\$(html_escape "\${PREV_IP}")</code>"
  if [ -n "\${PREV_USER}" ]; then
    PREV_LINE="\${PREV_LINE} (\$(html_escape "\${PREV_USER}"))"
  fi
else
  PREV_LINE="首次记录"
fi

HEADER="🔐 <b>SSH 登录提醒</b>"
if [ "\${MODE}" = "test" ]; then
  HEADER="🧪 <b>SSH 登录通知测试</b>"
elif [ "\${EVENT_TYPE}" = "close_session" ]; then
  HEADER="🚪 <b>SSH 退出提醒</b>"
fi

SRC_LINE="<code>\$(html_escape "\${SOURCE_IP}")</code>"
if [ -n "\${GEO_TEXT}" ]; then
  SRC_LINE="\${SRC_LINE} · \$(html_escape "\${GEO_TEXT}")"
fi

MSG="\${HEADER}
━━━━━━━━━━━━━━━━━━
🖥 节点: <b>\$(html_escape "\${NODE_DISPLAY}")</b>
🌐 VPS IP: <code>\$(html_escape "\${VPS_IP_DISPLAY}")</code>
👤 用户: <code>\$(html_escape "\${LOGIN_USER}")</code>
📍 来源: \${SRC_LINE}
🕒 时间: \$(html_escape "\${NOW_STR}")
🕘 上次登录: \${PREV_LINE}
🔌 会话: \$(html_escape "\${LOGIN_SERVICE}") / \$(html_escape "\${LOGIN_TTY}")"

if [ "\${MODE}" = "test" ]; then
  MSG="\${MSG}
✅ <i>这是一条由 TaoBox 发送的测试通知，说明 Bot 配置正常。</i>"
fi

API_BASE="\${TG_API_BASE%/}"
API_URL="\${API_BASE}/bot\${TG_TOKEN}/sendMessage"

CURL_ARGS=(
  -sS
  --connect-timeout 5
  --max-time 10
  -X POST "\${API_URL}"
  --data-urlencode "chat_id=\${TG_CHAT_ID}"
  --data-urlencode "text=\${MSG}"
  --data-urlencode "parse_mode=HTML"
  --data-urlencode "disable_web_page_preview=true"
)
if [ -n "\${TG_THREAD_ID}" ]; then
  CURL_ARGS+=(--data-urlencode "message_thread_id=\${TG_THREAD_ID}")
fi

RESP=""
SENT_OK=0
for attempt in 1 2; do
  RESP="\$(curl "\${CURL_ARGS[@]}" 2>&1 || true)"
  if printf '%s' "\${RESP}" | grep -Eq '"ok"[[:space:]]*:[[:space:]]*true'; then
    SENT_OK=1
    break
  fi
  [ "\${attempt}" -lt 2 ] && [ "\${MODE}" != "test" ] && sleep 2
done

if [ "\${SENT_OK}" -eq 1 ]; then
  if [ "\${MODE}" != "test" ] && [ "\${EVENT_TYPE}" = "open_session" ] && [ "\${TG_COOLDOWN_SEC:-0}" -gt 0 ] 2>/dev/null; then
    printf '%s\n' "\${NOW_EPOCH}" > "\${COOLDOWN_FILE}" 2>/dev/null || true
  fi
  log_line "[OK] mode=\${MODE} event=\${EVENT_TYPE} user=\${LOGIN_USER} ip=\${SOURCE_IP}"
  exit 0
fi

log_line "[FAIL] mode=\${MODE} event=\${EVENT_TYPE} user=\${LOGIN_USER} ip=\${SOURCE_IP} resp=\${RESP:0:180}"
if [ "\${MODE}" = "test" ]; then
  printf '%s\n' "\${RESP}" >&2
fi
exit 1
EOF

  ssh_tg_run_priv mkdir -p "${SSH_TG_BIN_DIR}" "${SSH_TG_STATE_DIR}/cooldown"
  ssh_tg_run_priv chmod 755 "${SSH_TG_BIN_DIR}"
  ssh_tg_run_priv chmod 700 "${SSH_TG_STATE_DIR}" "${SSH_TG_STATE_DIR}/cooldown"
  ssh_tg_run_priv cp "${tmp_hook}" "${SSH_TG_HOOK_SCRIPT}"
  ssh_tg_run_priv cp "${tmp_send}" "${SSH_TG_SEND_SCRIPT}"
  ssh_tg_run_priv chmod 755 "${SSH_TG_HOOK_SCRIPT}" "${SSH_TG_SEND_SCRIPT}"
  rm -f "${tmp_hook}" "${tmp_send}"
}

ssh_tg_enable_pam_hook() {
  if [ ! -f "${SSH_TG_PAM_FILE}" ]; then
    err "未找到 PAM 配置文件 ${SSH_TG_PAM_FILE}，无法挂载 SSH 登录通知。"
    return 1
  fi

  local tmp_pam=""
  tmp_pam="$(mktemp)"
  awk -v b="${SSH_TG_PAM_BEGIN}" -v e="${SSH_TG_PAM_END}" '
    BEGIN { skip = 0 }
    $0 == b { skip = 1; next }
    $0 == e { skip = 0; next }
    !skip { print }
  ' "${SSH_TG_PAM_FILE}" > "${tmp_pam}"

  {
    printf '\n%s\n' "${SSH_TG_PAM_BEGIN}"
    printf 'session optional pam_exec.so %s\n' "${SSH_TG_HOOK_SCRIPT}"
    printf '%s\n' "${SSH_TG_PAM_END}"
  } >> "${tmp_pam}"

  ssh_tg_run_priv cp -a "${SSH_TG_PAM_FILE}" "${SSH_TG_PAM_FILE}.taobox-bak-$(date +%Y%m%d-%H%M%S)"
  ssh_tg_run_priv cp "${tmp_pam}" "${SSH_TG_PAM_FILE}"
  rm -f "${tmp_pam}"
}

ssh_tg_disable_pam_hook() {
  [ -f "${SSH_TG_PAM_FILE}" ] || return 0
  ssh_tg_pam_is_enabled || return 0

  local tmp_pam=""
  tmp_pam="$(mktemp)"
  awk -v b="${SSH_TG_PAM_BEGIN}" -v e="${SSH_TG_PAM_END}" '
    BEGIN { skip = 0 }
    $0 == b { skip = 1; next }
    $0 == e { skip = 0; next }
    !skip { print }
  ' "${SSH_TG_PAM_FILE}" > "${tmp_pam}"

  ssh_tg_run_priv cp -a "${SSH_TG_PAM_FILE}" "${SSH_TG_PAM_FILE}.taobox-bak-$(date +%Y%m%d-%H%M%S)"
  ssh_tg_run_priv cp "${tmp_pam}" "${SSH_TG_PAM_FILE}"
  rm -f "${tmp_pam}"
}

ssh_tg_remove_legacy_pam_hook() {
  [ -f "${SSH_TG_PAM_FILE}" ] || return 0
  ssh_tg_legacy_pam_exists || return 0

  local tmp_pam=""
  tmp_pam="$(mktemp)"
  grep -Ev 'pam_exec\.so.*/usr/local/bin/ssh-login-tg\.sh' "${SSH_TG_PAM_FILE}" > "${tmp_pam}" || true
  ssh_tg_run_priv cp -a "${SSH_TG_PAM_FILE}" "${SSH_TG_PAM_FILE}.taobox-legacy-bak-$(date +%Y%m%d-%H%M%S)"
  ssh_tg_run_priv cp "${tmp_pam}" "${SSH_TG_PAM_FILE}"
  rm -f "${tmp_pam}"
}

ssh_tg_check_and_fix_usepam() {
  local pam_status=""
  pam_status="$(effective_sshd_status usepam)"
  if [ "${pam_status}" = "yes" ] || [ "${pam_status}" = "unknown" ] || [ -z "${pam_status}" ]; then
    return 0
  fi

  warn "检测到当前 sshd 的 UsePAM=${pam_status}，PAM 登录钩子不会触发！"
  local confirm=""
  prompt_read -p "是否自动开启 UsePAM yes 并安全重载 SSH 服务？[Y/n]: " confirm || return 0
  case "${confirm}" in
    n|N)
      warn "未修改 UsePAM，请稍后手动在 sshd_config 中开启 UsePAM yes。"
      return 0
      ;;
  esac

  local tmp_script=""
  tmp_script="$(mktemp)"
  cat > "${tmp_script}" <<'EOF'
set -e
CONFIG="/etc/ssh/sshd_config"
if grep -Eq '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\.d/\*\.conf' "${CONFIG}" 2>/dev/null; then
  mkdir -p /etc/ssh/sshd_config.d
  printf '# Managed by TaoBox SSH TG\nUsePAM yes\n' > /etc/ssh/sshd_config.d/05-taobox-usepam.conf
else
  cp -a "${CONFIG}" "${CONFIG}.taobox-pam-bak-$(date +%Y%m%d-%H%M%S)"
  if grep -Eq '^[[:space:]]*UsePAM[[:space:]]+' "${CONFIG}"; then
    sed -i 's/^[[:space:]]*UsePAM[[:space:]].*/UsePAM yes/' "${CONFIG}"
  else
    printf '\nUsePAM yes\n' >> "${CONFIG}"
  fi
fi

if command -v sshd >/dev/null 2>&1; then
  sshd -t
elif [ -x /usr/sbin/sshd ]; then
  /usr/sbin/sshd -t
fi

systemctl reload sshd 2>/dev/null || systemctl reload ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || systemctl restart ssh 2>/dev/null || service sshd reload 2>/dev/null || service ssh reload 2>/dev/null
EOF
  if ssh_tg_run_priv bash "${tmp_script}"; then
    ok "已开启 UsePAM yes 并重载 SSH 服务。"
  else
    err "开启 UsePAM 失败，请手动检查 /etc/ssh/sshd_config。"
  fi
  rm -f "${tmp_script}"
}

ssh_tg_verify_bot_token_online() {
  local token="$1"
  local api_base="$2"
  local url="$(ssh_tg_normalize_api_base "${api_base}")/bot${token}/getMe"
  local resp=""
  resp="$(curl -sS --connect-timeout 5 --max-time 8 "${url}" 2>&1 || true)"
  if ssh_tg_json_is_ok "${resp}"; then
    local uname=""
    uname="$(ssh_tg_json_extract_string_field "${resp}" "username" || true)"
    printf '%s' "${uname}"
    return 0
  fi
  SSH_TG_LAST_API_ERROR="${resp}"
  return 1
}

ssh_tg_run_test_send() {
  if [ ! -x "${SSH_TG_SEND_SCRIPT}" ]; then
    err "通知发送脚本尚未安装，请先运行「一键配置向导」。"
    return 1
  fi

  local client_ip=""
  if [ -n "${SSH_CONNECTION:-}" ]; then
    client_ip="$(printf '%s' "${SSH_CONNECTION}" | awk '{print $1}')"
  fi
  [ -n "${client_ip}" ] || client_ip="127.0.0.1"

  local err_out=""
  local tmp_err=""
  tmp_err="$(mktemp)"
  if ssh_tg_run_priv "${SSH_TG_SEND_SCRIPT}" --test open_session "${CURRENT_USER}" "${client_ip}" "taobox-test" "sshd" 2>"${tmp_err}"; then
    rm -f "${tmp_err}"
    ok "测试通知发送成功！请检查你的 Telegram 是否已收到消息。"
    return 0
  else
    err_out="$(cat "${tmp_err}" 2>/dev/null || true)"
    rm -f "${tmp_err}"
    err "测试通知发送失败。"
    warn "排查建议：$(ssh_tg_explain_api_error "${err_out}")"
    return 1
  fi
}

option_ssh_tg_wizard() {
  require_cmd curl || return 1

  ssh_tg_load_config || true
  local existing_token="${SSH_TG_CFG_TOKEN}"
  local existing_chat="${SSH_TG_CFG_CHAT_ID}"
  local existing_thread="${SSH_TG_CFG_THREAD_ID}"
  local existing_label="${SSH_TG_CFG_NODE_LABEL:-$(hostname 2>/dev/null || echo vps)}"
  local existing_ip="${SSH_TG_CFG_VPS_IP}"
  local existing_cd="${SSH_TG_CFG_COOLDOWN_SEC:-${SSH_TG_DEFAULT_COOLDOWN}}"
  local existing_geo="${SSH_TG_CFG_GEOIP:-1}"
  local existing_logout="${SSH_TG_CFG_NOTIFY_LOGOUT:-0}"
  local existing_ignore_ips="${SSH_TG_CFG_IGNORE_IPS}"
  local existing_ignore_users="${SSH_TG_CFG_IGNORE_USERS}"
  local api_base="${SSH_TG_CFG_API_BASE:-${SSH_TG_DEFAULT_API_BASE}}"

  print_section_title "SSH 登录 Telegram 通知 · 一键配置向导"
  say "本向导会带你完成 Bot Token、Chat ID 获取与 PAM 登录钩子配置。"
  say "提示：通知采用 PAM optional + 后台异步发送，绝不会拖慢或阻断你的 SSH 登录。"
  print_divider

  # Step 1: API Base (advanced / reverse proxy)
  say "【第 1 步】Telegram API 地址（国内机器或直连不通时可填反代）"
  local input_api=""
  prompt_read -p "Telegram API 地址 [${api_base}]: " input_api || return 0
  if [ -n "${input_api}" ]; then
    if ! ssh_tg_is_valid_api_base "${input_api}"; then
      err "API 地址格式无效（需以 http:// 或 https:// 开头）。"
      return 1
    fi
    api_base="$(ssh_tg_normalize_api_base "${input_api}")"
  fi

  # Step 2: Bot Token
  printf '\n'
  say "【第 2 步】获取并填写 Bot Token"
  say "  1. 在 Telegram 搜索并打开 @BotFather"
  say "  2. 发送 /newbot，按提示输入机器人名称和以 bot 结尾的用户名"
  say "  3. 复制返回的 HTTP API Token（形如 123456789:AAxxxxxx...）"
  say "  4. 重要：点开你的新机器人并点击 Start（或拉进群组），否则无法发消息"

  local token=""
  local bot_username=""
  while true; do
    local input_token=""
    if [ -n "${existing_token}" ]; then
      prompt_read -p "Bot Token [回车沿用当前 $(ssh_tg_mask_token "${existing_token}")]: " input_token || return 0
      token="${input_token:-${existing_token}}"
    else
      prompt_read -p "请输入 Bot Token: " input_token || return 0
      token="${input_token}"
    fi
    token="$(printf '%s' "${token}" | tr -d '[:space:]')"

    if [ -z "${token}" ]; then
      warn "Bot Token 不能为空（输入 q 取消）。"
      continue
    fi
    if [ "${token}" = "q" ] || [ "${token}" = "Q" ]; then
      warn "已取消配置。"
      return 0
    fi
    if ! ssh_tg_is_valid_token "${token}"; then
      warn "Token 格式看起来不对（应为 数字:字母数字下划线短横线），请重新粘贴。"
      continue
    fi

    say "正在校验 Bot Token..."
    SSH_TG_LAST_API_ERROR=""
    if bot_username="$(ssh_tg_verify_bot_token_online "${token}" "${api_base}")"; then
      if [ -n "${bot_username}" ]; then
        ok "Token 校验通过！机器人: @${bot_username} (https://t.me/${bot_username})"
      else
        ok "Token 校验通过！"
      fi
      break
    else
      warn "在线校验失败：$(ssh_tg_explain_api_error "${SSH_TG_LAST_API_ERROR}")"
      local retry_choice=""
      prompt_read -p "请选择 [r]重试 / [p]修改API反代 / [s]跳过校验继续 / [q]退出 [r]: " retry_choice || return 0
      case "${retry_choice:-r}" in
        p|P)
          prompt_read -p "请输入新的 Telegram API 地址 [${api_base}]: " input_api || return 0
          if [ -n "${input_api}" ] && ssh_tg_is_valid_api_base "${input_api}"; then
            api_base="$(ssh_tg_normalize_api_base "${input_api}")"
          fi
          ;;
        s|S)
          warn "已跳过在线校验，继续配置。"
          break
          ;;
        q|Q)
          warn "已取消配置。"
          return 0
          ;;
      esac
    fi
  done

  # Step 3: Chat ID (Auto-detect + manual fallback)
  printf '\n'
  say "【第 3 步】获取并填写 Chat ID（接收通知的个人或群组 ID）"
  say "  方式 A（推荐自动识别）："
  if [ -n "${bot_username}" ]; then
    say "    现在用 Telegram 打开 https://t.me/${bot_username} 发送任意消息（如 hi 或 /start），"
  else
    say "    现在用 Telegram 打开你的机器人发送任意消息（如 hi 或 /start），"
  fi
  say "    如果想发到群组，把机器人拉进群并在群里发一条消息，然后回来按回车自动识别。"
  say "  方式 B（手动获取）："
  say "    个人 ID 可在 Telegram 搜索 @userinfobot 或 @getmyid_bot 点击 Start 查看；"
  say "    群组/频道 ID 通常以 - 或 -100 开头。"

  local chat_id=""
  while true; do
    local mode_hint="回车=自动识别, m=手动输入"
    if [ -n "${existing_chat}" ]; then
      mode_hint="回车=沿用(${existing_chat}), a=自动识别, m=手动输入"
    fi
    local cid_action=""
    prompt_read -p "获取 Chat ID (${mode_hint}): " cid_action || return 0

    if [ -z "${cid_action}" ] && [ -n "${existing_chat}" ]; then
      chat_id="${existing_chat}"
      break
    fi

    if [ "${cid_action}" = "m" ] || [ "${cid_action}" = "M" ]; then
      local manual_id=""
      prompt_read -p "请手动输入 Chat ID（数字，群组含负号如 -100xxxx）: " manual_id || return 0
      manual_id="$(printf '%s' "${manual_id}" | tr -d '[:space:]')"
      if ssh_tg_is_valid_chat_id "${manual_id}"; then
        chat_id="${manual_id}"
        break
      fi
      warn "Chat ID 必须是纯数字（群组可带前缀负号 -）。"
      continue
    fi

    if [ -z "${cid_action}" ] || [ "${cid_action}" = "a" ] || [ "${cid_action}" = "A" ]; then
      say "正在从 Telegram 获取最近对话..."
      local upd_resp=""
      upd_resp="$(curl -sS --connect-timeout 5 --max-time 8 "${api_base}/bot${token}/getUpdates?limit=20" 2>&1 || true)"
      if ! ssh_tg_json_is_ok "${upd_resp}"; then
        warn "自动识别失败：$(ssh_tg_explain_api_error "${upd_resp}")"
        say "你可以输入 m 改用手动输入。"
        continue
      fi

      local chats_tsv=""
      chats_tsv="$(ssh_tg_parse_getupdates_chats "${upd_resp}")"
      if [ -z "${chats_tsv}" ]; then
        warn "暂未检测到任何消息记录。"
        say "请先在 Telegram 给你的机器人发送一条消息（如 hi），再回来按回车重试；或输入 m 手动填写。"
        continue
      fi

      say "检测到以下会话："
      local idx=0
      local cid_list=()
      local c_id="" c_type="" c_label=""
      while IFS=$'\t' read -r c_id c_type c_label; do
        [ -n "${c_id}" ] || continue
        idx=$((idx + 1))
        cid_list+=("${c_id}")
        printf '  [%d] %-8s | %s | ID: %s\n' "${idx}" "$(ssh_tg_chat_type_cn "${c_type}")" "${c_label}" "${c_id}"
      done <<< "${chats_tsv}"

      local pick=""
      prompt_read -p "请选择序号 [1]（或输入 r 刷新 / m 手动输入）: " pick || return 0
      pick="${pick:-1}"
      if [ "${pick}" = "r" ] || [ "${pick}" = "R" ]; then
        continue
      elif [ "${pick}" = "m" ] || [ "${pick}" = "M" ]; then
        prompt_read -p "请手动输入 Chat ID: " manual_id || return 0
        manual_id="$(printf '%s' "${manual_id}" | tr -d '[:space:]')"
        if ssh_tg_is_valid_chat_id "${manual_id}"; then
          chat_id="${manual_id}"
          break
        fi
        warn "Chat ID 格式无效。"
        continue
      elif printf '%s' "${pick}" | grep -Eq '^[0-9]+$' && [ "${pick}" -ge 1 ] && [ "${pick}" -le "${#cid_list[@]}" ]; then
        chat_id="${cid_list[$((pick - 1))]}"
        ok "已选择 Chat ID: ${chat_id}"
        break
      else
        warn "无效选择，请重新输入。"
      fi
    elif ssh_tg_is_valid_chat_id "${cid_action}"; then
      chat_id="${cid_action}"
      break
    else
      warn "输入无效，请按提示操作或直接输入纯数字 Chat ID。"
    fi
  done

  # Optional thread ID (for supergroup topics)
  local thread_id="${existing_thread}"
  case "${chat_id}" in
    -100*)
      local input_thread=""
      prompt_read -p "超级群组话题 ID (可选，不填默认主群) [${thread_id:-无}]: " input_thread || return 0
      if [ "${input_thread}" = "-" ] || [ "${input_thread}" = "none" ]; then
        thread_id=""
      elif [ -n "${input_thread}" ]; then
        if ssh_tg_is_valid_thread_id "${input_thread}"; then
          thread_id="${input_thread}"
        else
          warn "话题 ID 必须为纯数字，已忽略。"
        fi
      fi
      ;;
    *)
      thread_id=""
      ;;
  esac

  # Step 4: Node label, VPS IP, Cooldown & Preferences
  printf '\n'
  say "【第 4 步】通知参数与防刷屏设置"

  local node_label=""
  prompt_read -p "服务器备注名（方便区分多台 VPS）[默认 ${existing_label}]: " node_label || return 0
  node_label="${node_label:-${existing_label}}"

  local detected_ip="${existing_ip}"
  if [ -z "${detected_ip}" ] || [ "${detected_ip}" = "unknown" ]; then
    say "正在检测本机公网 IP..."
    detected_ip="$(ssh_tg_detect_public_ip)"
  fi
  local vps_ip=""
  prompt_read -p "本机公网 IP 显示值 [${detected_ip}]: " vps_ip || return 0
  vps_ip="${vps_ip:-${detected_ip}}"

  local cooldown_sec="${existing_cd}"
  while true; do
    local cd_input=""
    prompt_read -p "同 IP 冷却时间（防刷屏，支持 30m / 1800 / 1h / 0关闭）[默认 $(ssh_tg_format_cooldown "${cooldown_sec}")]: " cd_input || return 0
    if [ -z "${cd_input}" ]; then
      break
    fi
    local parsed_cd=""
    if parsed_cd="$(ssh_tg_parse_cooldown_seconds "${cd_input}")"; then
      cooldown_sec="${parsed_cd}"
      break
    fi
    warn "格式无效，请输入如 30m、1800、1h 或 0。"
  done

  local geoip="${existing_geo}"
  local geo_default="Y/n"
  [ "${geoip}" = "0" ] && geo_default="y/N"
  local geo_input=""
  prompt_read -p "是否异步查询登录来源 IP 归属地（2秒超时，失败自动跳过）？[${geo_default}]: " geo_input || return 0
  case "${geo_input}" in
    y|Y) geoip="1" ;;
    n|N) geoip="0" ;;
  esac

  local notify_logout="${existing_logout}"
  local logout_default="y/N"
  [ "${notify_logout}" = "1" ] && logout_default="Y/n"
  local logout_input=""
  prompt_read -p "是否同时开启 SSH 退出会话提醒？[${logout_default}]: " logout_input || return 0
  case "${logout_input}" in
    y|Y) notify_logout="1" ;;
    n|N) notify_logout="0" ;;
  esac

  local ignore_ips="${existing_ignore_ips}"
  local ips_input=""
  prompt_read -p "免通知来源 IP 白名单（逗号分隔，填 - 清空）[当前: ${ignore_ips:-无}]: " ips_input || return 0
  if [ "${ips_input}" = "-" ]; then
    ignore_ips=""
  elif [ -n "${ips_input}" ]; then
    ignore_ips="$(ssh_tg_normalize_list "${ips_input}")"
  fi

  local ignore_users="${existing_ignore_users}"
  local users_input=""
  prompt_read -p "免通知登录用户白名单（逗号分隔，填 - 清空）[当前: ${ignore_users:-无}]: " users_input || return 0
  if [ "${users_input}" = "-" ]; then
    ignore_users=""
  elif [ -n "${users_input}" ]; then
    ignore_users="$(ssh_tg_normalize_list "${users_input}")"
  fi

  # Step 5: Save, install, hook PAM, check UsePAM & legacy script, send test
  printf '\n'
  say "【第 5 步】写入配置并启用 PAM 登录钩子..."
  ssh_tg_write_config "1" "${token}" "${chat_id}" "${thread_id}" "${node_label}" "${vps_ip}" "${cooldown_sec}" "${geoip}" "${notify_logout}" "${ignore_ips}" "${ignore_users}" "${api_base}"
  ssh_tg_install_scripts
  ssh_tg_enable_pam_hook
  ok "配置已保存至 ${SSH_TG_CONF_FILE} (权限 600)，PAM 钩子已生效。"

  if ssh_tg_legacy_pam_exists; then
    warn "检测到 /etc/pam.d/sshd 中存在旧版 /usr/local/bin/ssh-login-tg.sh 钩子，同时保留会导致每次登录收到两条重复通知。"
    local rm_legacy=""
    prompt_read -p "是否自动清理旧版 PAM 钩子（保留备份）？[Y/n]: " rm_legacy || true
    case "${rm_legacy}" in
      n|N) warn "已保留旧版 PAM 钩子。" ;;
      *)
        ssh_tg_remove_legacy_pam_hook
        ok "已清理旧版 ssh-login-tg.sh PAM 钩子。"
        ;;
    esac
  fi

  ssh_tg_check_and_fix_usepam

  printf '\n'
  say "正在发送一条测试通知以验证配置..."
  ssh_tg_run_test_send || true
}

option_ssh_tg_edit_settings() {
  if ! ssh_tg_load_config; then
    warn "尚未配置 SSH 登录 Telegram 通知，请先运行「1. 一键配置向导」。"
    return 0
  fi

  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "修改 SSH Telegram 通知配置"
    say "  1. 服务器备注名 : ${SSH_TG_CFG_NODE_LABEL:-$(hostname 2>/dev/null || echo unknown)}"
    say "  2. 本机公网 IP  : ${SSH_TG_CFG_VPS_IP:-unknown}"
    say "  3. 同 IP 冷却   : $(ssh_tg_format_cooldown "${SSH_TG_CFG_COOLDOWN_SEC}")"
    say "  4. IP 归属地    : $([ "${SSH_TG_CFG_GEOIP}" = "1" ] && echo '已开启' || echo '已关闭')"
    say "  5. 退出提醒     : $([ "${SSH_TG_CFG_NOTIFY_LOGOUT}" = "1" ] && echo '已开启' || echo '已关闭')"
    say "  6. IP 白名单    : ${SSH_TG_CFG_IGNORE_IPS:-无}"
    say "  7. 用户白名单   : ${SSH_TG_CFG_IGNORE_USERS:-无}"
    say "  8. 话题 ID      : ${SSH_TG_CFG_THREAD_ID:-无}"
    say "  9. API 反代地址 : ${SSH_TG_CFG_API_BASE}"
    print_divider
    menu_back_item
    print_divider
    prompt_read -p "请选择要修改的项 [0-9]: " choice || return 0
    printf '\n'

    local val=""
    local changed=0
    case "${choice}" in
      1)
        prompt_read -p "新的服务器备注名 [${SSH_TG_CFG_NODE_LABEL}]: " val || return 0
        if [ -n "${val}" ]; then SSH_TG_CFG_NODE_LABEL="${val}"; changed=1; fi
        ;;
      2)
        local auto_ip=""
        auto_ip="$(ssh_tg_detect_public_ip)"
        prompt_read -p "新的本机公网 IP [回车使用自动检测 ${auto_ip}]: " val || return 0
        SSH_TG_CFG_VPS_IP="${val:-${auto_ip}}"
        changed=1
        ;;
      3)
        prompt_read -p "新的同 IP 冷却时间（如 30m / 1800 / 1h / 0）: " val || return 0
        local parsed=""
        if parsed="$(ssh_tg_parse_cooldown_seconds "${val}")"; then
          SSH_TG_CFG_COOLDOWN_SEC="${parsed}"
          changed=1
        else
          warn "格式无效。"
        fi
        ;;
      4)
        if [ "${SSH_TG_CFG_GEOIP}" = "1" ]; then SSH_TG_CFG_GEOIP="0"; else SSH_TG_CFG_GEOIP="1"; fi
        changed=1
        ;;
      5)
        if [ "${SSH_TG_CFG_NOTIFY_LOGOUT}" = "1" ]; then SSH_TG_CFG_NOTIFY_LOGOUT="0"; else SSH_TG_CFG_NOTIFY_LOGOUT="1"; fi
        changed=1
        ;;
      6)
        prompt_read -p "免通知 IP 白名单（逗号分隔，填 - 清空）: " val || return 0
        if [ "${val}" = "-" ]; then
          SSH_TG_CFG_IGNORE_IPS=""
          changed=1
        elif [ -n "${val}" ]; then
          SSH_TG_CFG_IGNORE_IPS="$(ssh_tg_normalize_list "${val}")"
          changed=1
        fi
        ;;
      7)
        prompt_read -p "免通知用户白名单（逗号分隔，填 - 清空）: " val || return 0
        if [ "${val}" = "-" ]; then
          SSH_TG_CFG_IGNORE_USERS=""
          changed=1
        elif [ -n "${val}" ]; then
          SSH_TG_CFG_IGNORE_USERS="$(ssh_tg_normalize_list "${val}")"
          changed=1
        fi
        ;;
      8)
        prompt_read -p "超级群组话题 ID（纯数字，填 - 清空）: " val || return 0
        if [ "${val}" = "-" ]; then
          SSH_TG_CFG_THREAD_ID=""
          changed=1
        elif ssh_tg_is_valid_thread_id "${val}" && [ -n "${val}" ]; then
          SSH_TG_CFG_THREAD_ID="${val}"
          changed=1
        else
          warn "话题 ID 必须是纯数字。"
        fi
        ;;
      9)
        prompt_read -p "Telegram API 地址 [回车恢复默认 ${SSH_TG_DEFAULT_API_BASE}]: " val || return 0
        val="${val:-${SSH_TG_DEFAULT_API_BASE}}"
        if ssh_tg_is_valid_api_base "${val}"; then
          SSH_TG_CFG_API_BASE="$(ssh_tg_normalize_api_base "${val}")"
          changed=1
        else
          warn "API 地址必须以 http:// 或 https:// 开头。"
        fi
        ;;
      0) return 0 ;;
      *) warn "无效选项。" ;;
    esac

    if [ "${changed}" -eq 1 ]; then
      ssh_tg_write_config "${SSH_TG_CFG_ENABLED}" "${SSH_TG_CFG_TOKEN}" "${SSH_TG_CFG_CHAT_ID}" "${SSH_TG_CFG_THREAD_ID}" "${SSH_TG_CFG_NODE_LABEL}" "${SSH_TG_CFG_VPS_IP}" "${SSH_TG_CFG_COOLDOWN_SEC}" "${SSH_TG_CFG_GEOIP}" "${SSH_TG_CFG_NOTIFY_LOGOUT}" "${SSH_TG_CFG_IGNORE_IPS}" "${SSH_TG_CFG_IGNORE_USERS}" "${SSH_TG_CFG_API_BASE}"
      ok "配置已更新并立即生效。"
    fi
    pause
  done
}

option_ssh_tg_toggle_enabled() {
  if ! ssh_tg_load_config; then
    warn "尚未配置 SSH 登录 Telegram 通知，请先运行「1. 一键配置向导」。"
    return 0
  fi

  if [ "${SSH_TG_CFG_ENABLED}" = "1" ] && ssh_tg_pam_is_enabled; then
    SSH_TG_CFG_ENABLED="0"
    ssh_tg_write_config "${SSH_TG_CFG_ENABLED}" "${SSH_TG_CFG_TOKEN}" "${SSH_TG_CFG_CHAT_ID}" "${SSH_TG_CFG_THREAD_ID}" "${SSH_TG_CFG_NODE_LABEL}" "${SSH_TG_CFG_VPS_IP}" "${SSH_TG_CFG_COOLDOWN_SEC}" "${SSH_TG_CFG_GEOIP}" "${SSH_TG_CFG_NOTIFY_LOGOUT}" "${SSH_TG_CFG_IGNORE_IPS}" "${SSH_TG_CFG_IGNORE_USERS}" "${SSH_TG_CFG_API_BASE}"
    ssh_tg_disable_pam_hook
    ok "已暂停 SSH 登录 Telegram 通知（配置已保留，可随时重新启用）。"
  else
    SSH_TG_CFG_ENABLED="1"
    ssh_tg_write_config "${SSH_TG_CFG_ENABLED}" "${SSH_TG_CFG_TOKEN}" "${SSH_TG_CFG_CHAT_ID}" "${SSH_TG_CFG_THREAD_ID}" "${SSH_TG_CFG_NODE_LABEL}" "${SSH_TG_CFG_VPS_IP}" "${SSH_TG_CFG_COOLDOWN_SEC}" "${SSH_TG_CFG_GEOIP}" "${SSH_TG_CFG_NOTIFY_LOGOUT}" "${SSH_TG_CFG_IGNORE_IPS}" "${SSH_TG_CFG_IGNORE_USERS}" "${SSH_TG_CFG_API_BASE}"
    ssh_tg_install_scripts
    ssh_tg_enable_pam_hook
    ssh_tg_check_and_fix_usepam
    ok "已启用 SSH 登录 Telegram 通知。"
  fi
}

option_ssh_tg_status_and_logs() {
  print_section_title "SSH 登录 Telegram 通知 · 状态与日志"

  local usepam_status=""
  usepam_status="$(effective_sshd_status usepam)"
  say "  运行状态  : $(get_ssh_tg_summary)"
  say "  PAM 钩子  : $(ssh_tg_pam_is_enabled && echo "已挂载 (${SSH_TG_PAM_FILE})" || echo "未挂载")"
  say "  UsePAM    : ${usepam_status}"
  if ssh_tg_legacy_pam_exists; then
    warn "  旧版钩子  : 检测到 /usr/local/bin/ssh-login-tg.sh（建议重新运行向导清理以避免重复通知）"
  fi

  if ssh_tg_load_config; then
    print_divider
    say "  Bot Token : $(ssh_tg_mask_token "${SSH_TG_CFG_TOKEN}")"
    say "  Chat ID   : ${SSH_TG_CFG_CHAT_ID}"
    [ -n "${SSH_TG_CFG_THREAD_ID}" ] && say "  话题 ID   : ${SSH_TG_CFG_THREAD_ID}"
    say "  节点备注  : ${SSH_TG_CFG_NODE_LABEL:-$(hostname 2>/dev/null || echo unknown)}"
    say "  VPS IP    : ${SSH_TG_CFG_VPS_IP:-unknown}"
    say "  去重冷却  : $(ssh_tg_format_cooldown "${SSH_TG_CFG_COOLDOWN_SEC}")"
    say "  IP 归属地 : $([ "${SSH_TG_CFG_GEOIP}" = "1" ] && echo '开启' || echo '关闭')"
    say "  退出提醒  : $([ "${SSH_TG_CFG_NOTIFY_LOGOUT}" = "1" ] && echo '开启' || echo '关闭')"
    say "  IP 白名单 : ${SSH_TG_CFG_IGNORE_IPS:-无}"
    say "  用户白名单: ${SSH_TG_CFG_IGNORE_USERS:-无}"
    say "  API 地址  : ${SSH_TG_CFG_API_BASE}"
  else
    say "  配置文件  : 尚未创建"
  fi

  local last_file="${SSH_TG_STATE_DIR}/last_login.tsv"
  if [ -r "${last_file}" ] || ssh_tg_run_priv test -r "${last_file}" 2>/dev/null; then
    local l_epoch="" l_time="" l_ip="" l_user=""
    IFS=$'\t' read -r l_epoch l_time l_ip l_user <<< "$(ssh_tg_run_priv cat "${last_file}" 2>/dev/null || true)"
    if [ -n "${l_time}" ] && [ -n "${l_ip}" ]; then
      say "  上次记录  : ${l_time} | ${l_ip} (${l_user:-unknown})"
    fi
  fi

  print_divider
  say "最近日志 (${SSH_TG_LOG_FILE}):"
  if [ -f "${SSH_TG_LOG_FILE}" ] || ssh_tg_run_priv test -f "${SSH_TG_LOG_FILE}" 2>/dev/null; then
    ssh_tg_run_priv tail -n 25 "${SSH_TG_LOG_FILE}" 2>/dev/null || true
  else
    say "  (暂无日志记录)"
  fi
}

option_ssh_tg_uninstall() {
  warn "此操作将移除 SSH 登录 Telegram 通知的 PAM 钩子、脚本、配置、状态记录与日志。"
  local confirm=""
  prompt_read -p "确认彻底卸载 SSH 登录 Telegram 通知？[y/N]: " confirm || return 0
  case "${confirm}" in
    y|Y) ;;
    *)
      warn "已取消卸载。"
      return 0
      ;;
  esac

  ssh_tg_disable_pam_hook || true
  ssh_tg_run_priv rm -rf "${SSH_TG_CONF_DIR}" "${SSH_TG_BIN_DIR}" "${SSH_TG_STATE_DIR}"
  ssh_tg_run_priv rm -f "${SSH_TG_LOG_FILE}"

  if ssh_tg_legacy_pam_exists; then
    local rm_legacy=""
    prompt_read -p "检测到旧版 /usr/local/bin/ssh-login-tg.sh PAM 钩子，是否一并清理？[y/N]: " rm_legacy || true
    case "${rm_legacy}" in
      y|Y)
        ssh_tg_remove_legacy_pam_hook || true
        ok "已一并清理旧版 PAM 钩子。"
        ;;
    esac
  fi

  ok "SSH 登录 Telegram 通知已彻底卸载。"
}

ssh_tg_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "SSH 登录 Telegram 通知"
    say "  当前状态 : $(get_ssh_tg_summary)"
    say "  UsePAM   : $(effective_sshd_status usepam)    冷却默认 : 同 IP 30 分钟不重复发"
    print_divider
    menu_item "1" "一键配置向导（含 Token / Chat ID 获取教程）"
    menu_item "2" "发送测试通知"
    menu_item "3" "修改通知配置（备注 / 冷却 / 归属地 / 白名单 / 反代）"
    menu_item "4" "启用 / 暂停通知（保留配置）"
    menu_item "5" "查看配置、诊断与最近日志"
    menu_item "6" "卸载 SSH 登录通知"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_ssh_tg_wizard || true; pause ;;
      2) ssh_tg_run_test_send || true; pause ;;
      3) option_ssh_tg_edit_settings || true ;;
      4) option_ssh_tg_toggle_enabled || true; pause ;;
      5) option_ssh_tg_status_and_logs || true; pause ;;
      6) option_ssh_tg_uninstall || true; pause ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。"; pause ;;
    esac
  done
}

option_disable_password_login() {
  say "请先确保你已经在新终端里测试过公钥登录。"
  prompt_read -p "确认关闭密码登录？[y/N]: " confirm
  case "${confirm}" in
    y|Y)
      apply_password_mode "no" "no" "no" "prohibit-password"
      ok "密码登录已关闭。"
      ;;
    *)
      warn "已取消。"
      ;;
  esac
}

option_enable_password_login() {
  prompt_read -p "确认开启密码登录？[y/N]: " confirm
  case "${confirm}" in
    y|Y)
      apply_password_mode "yes" "yes" "yes" "yes"
      ok "密码登录已开启。"
      ;;
    *)
      warn "已取消。"
      ;;
  esac
}

print_toolbox_menu() {
  clear 2>/dev/null || true
  print_logo
  print_section_title "主菜单"
  say "  密码登录 : $(password_status_text)    公钥条数 : $(count_authorized_keys)"
  say "  多协议   : $(get_singbox_summary)    到期关机 : $(get_auto_shutdown_summary)"
  print_divider
  menu_item "1" "SSH 登录管理"
  menu_item "2" "多协议脚本（sing-box · 全架构）"
  menu_item "3" "Docker + NPM 安装 / 容器管理"
  menu_item "4" "端口转发 / Realm"
  menu_item "5" "网络工具 / BBR / 防火墙"
  menu_item "6" "系统工具 / 清理 / DD"
  menu_item "7" "更新工具箱"
  menu_item "8" "卸载 TaoBox（保留业务数据）"
  menu_exit_item
  print_divider
}

docker_npm_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "Docker + Nginx Proxy Manager"
    print_docker_npm_menu_status
    print_divider
    menu_item "1" "安装 / 卸载 Docker 与 NPM（上游管理器）"
    menu_item "2" "Docker + NPM 状态总览"
    menu_item "3" "NPM 专项管理"
    menu_item "4" "Docker 容器管理"
    menu_item "5" "Docker 镜像 / 空间清理"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_run_npm_docker || true ;;
      2) option_docker_status || true; pause ;;
      3) npm_menu_loop ;;
      4) docker_menu_loop ;;
      5) docker_storage_menu_loop ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。"; pause ;;
    esac
  done
}

npm_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "Nginx Proxy Manager 管理"
    say "  当前状态: $(npm_state_text "$(get_npm_summary)")"
    print_divider
    menu_item "1" "查看 NPM 状态 / 面板地址"
    menu_item "2" "启动 NPM"
    menu_item "3" "停止 NPM"
    menu_item "4" "重启 NPM"
    menu_item "5" "查看最近日志"
    menu_item "6" "拉取最新镜像并更新 NPM"
    menu_item "7" "备份 NPM 配置、数据和证书"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_npm_status || true ;;
      2) option_npm_start || true ;;
      3) option_npm_stop || true ;;
      4) option_npm_restart || true ;;
      5) option_npm_logs || true ;;
      6) option_npm_update || true ;;
      7) option_npm_backup || true ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。" ;;
    esac
    pause
  done
}

docker_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "Docker 容器管理"
    print_divider
    menu_item "1" "查看全部容器（带编号）"
    menu_item "2" "启动单个容器"
    menu_item "3" "停止单个容器"
    menu_item "4" "重启单个容器"
    menu_item "5" "查看容器最近日志"
    menu_item "6" "实时跟踪容器日志"
    menu_item "7" "查看单个容器资源占用"
    menu_item "8" "查看单个容器详情"
    menu_item "9" "删除已停止容器"
    menu_item "10" "启动全部容器"
    menu_item "11" "停止全部运行中容器"
    menu_item "12" "重启全部运行中容器"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_docker_list_all || true ;;
      2) option_docker_control_one start "启动" || true ;;
      3) option_docker_control_one stop "停止" || true ;;
      4) option_docker_control_one restart "重启" || true ;;
      5) option_docker_logs || true ;;
      6) option_docker_live_logs || true ;;
      7) option_docker_stats_one || true ;;
      8) option_docker_inspect_one || true ;;
      9) option_docker_remove_one || true ;;
      10) option_docker_start_all || true ;;
      11) option_docker_stop_all || true ;;
      12) option_docker_restart_all || true ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。" ;;
    esac
    pause
  done
}

docker_storage_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "Docker 镜像 / 空间清理"
    warn "以下清理项默认不删除 Docker 数据卷。"
    print_divider
    menu_item "1" "查看 Docker 空间占用"
    menu_item "2" "查看本地镜像"
    menu_item "3" "清理已停止容器"
    menu_item "4" "清理悬空镜像"
    menu_item "5" "清理构建缓存"
    menu_item "6" "常规 system prune（不删数据卷）"
    menu_item "7" "深度 system prune -a（不删数据卷）"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_docker_disk_usage || true ;;
      2) option_docker_images || true ;;
      3) option_docker_prune_stopped || true ;;
      4) option_docker_prune_images || true ;;
      5) option_docker_prune_build_cache || true ;;
      6) option_docker_prune || true ;;
      7) option_docker_prune_all_images || true ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。" ;;
    esac
    pause
  done
}

realm_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "端口转发 / Realm"
    say "  当前状态: $(get_realm_summary)    规则总数: $(realm_rules_record_count)"
    print_divider
    menu_item "1" "安装 / 更新 Realm"
    menu_item "2" "添加转发规则"
    menu_item "3" "查看转发规则"
    menu_item "4" "启用 / 停用规则"
    menu_item "5" "删除转发规则"
    menu_item "6" "查看 Realm 状态"
    menu_item "7" "查看最近日志"
    menu_item "8" "卸载 Realm"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_install_realm || true ;;
      2) option_add_realm_rule || true ;;
      3) option_list_realm_rules || true ;;
      4) option_toggle_realm_rule || true ;;
      5) option_delete_realm_rule || true ;;
      6) option_realm_status || true ;;
      7) option_realm_logs || true ;;
      8) option_uninstall_realm || true ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。" ;;
    esac
    pause
  done
}

firewall_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "防火墙与常用端口放行"
    say "  当前状态: $(get_firewall_summary)"
    print_divider
    menu_item "1" "放行 SSH (22/tcp)"
    menu_item "2" "放行 HTTP (80/tcp)"
    menu_item "3" "放行 HTTPS (443/tcp)"
    menu_item "4" "一次放行 22/80/443"
    menu_item "5" "放行自定义端口"
    menu_item "6" "查看防火墙状态"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) allow_firewall_port 22 tcp || true ;;
      2) allow_firewall_port 80 tcp || true ;;
      3) allow_firewall_port 443 tcp || true ;;
      4) option_allow_common_ports || true ;;
      5) option_allow_custom_port || true ;;
      6) option_firewall_status || true ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。" ;;
    esac
    pause
  done
}

network_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "网络工具 / BBR / 防火墙"
    say "  拥塞控制: $(get_bbr_summary) ($(get_xanmod_summary))    防火墙: $(get_firewall_summary)"
    print_divider
    menu_item "1" "普通内核启用 BBR"
    menu_item "2" "普通内核查看 BBR 状态"
    menu_item "3" "BBR 直连/落地优化（智能带宽检测）"
    menu_item "4" "安装 NextTrace"
    menu_item "5" "Ping 测试"
    menu_item "6" "Traceroute / Tracepath"
    menu_item "7" "查看本机路由"
    menu_item "8" "WARP (Cloudflare · 双栈/出站)"
    menu_item "9" "安装 XanMod 内核 (BBRv3)"
    menu_item "10" "查看 XanMod / BBRv3 状态"
    menu_item "11" "NodeQuality 综合测评"
    menu_item "12" "防火墙与常用端口放行"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_enable_bbr || true; pause ;;
      2) option_bbr_info || true; pause ;;
      3) option_run_bbr_direct_optimize || true ;;
      4) option_run_nexttrace || true ;;
      5) option_ping_test || true; pause ;;
      6) option_trace_test || true; pause ;;
      7) option_show_ip_route || true; pause ;;
      8) option_run_warp || true ;;
      9) option_install_xanmod || true; pause ;;
      10) option_xanmod_info || true; pause ;;
      11) option_run_nodequality || true ;;
      12) firewall_menu_loop ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。"; pause ;;
    esac
  done
}

auto_shutdown_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "VPS 到期关机"
    say "  当前计划: $(get_auto_shutdown_summary)"
    say "  设置一个到期时间，到点后由 systemd 自动关闭 VPS。"
    print_divider
    menu_item "1" "设置到期时间"
    menu_item "2" "增加 1 个月"
    menu_item "3" "修改到期日期"
    menu_item "4" "查看剩余时间"
    menu_item "5" "取消自动关机"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_auto_shutdown_set_expiry || true ;;
      2) option_auto_shutdown_add_month || true ;;
      3) option_auto_shutdown_modify_expiry || true ;;
      4) option_auto_shutdown_view || true ;;
      5) option_auto_shutdown_cancel || true ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。" ;;
    esac
    pause
  done
}

system_tools_menu_loop() {
  local choice=""
  while true; do
    clear 2>/dev/null || true
    print_logo
    print_section_title "系统工具 / 清理 / DD"
    say "  到期关机: $(get_auto_shutdown_summary)"
    print_divider
    menu_item "1" "系统信息总览（内存 / 磁盘 / 端口）"
    menu_item "2" "查看监听端口"
    menu_item "3" "查看高占用进程"
    menu_item "4" "查看常见服务状态"
    menu_item "5" "系统清理（包缓存 / 无用依赖 / 日志）"
    menu_item "6" "重启 SSH 服务"
    menu_item "7" "查看最近登录"
    menu_item "8" "VPS 到期关机"
    menu_item "9" "重启服务器"
    menu_item "10" "DD 重装系统（危险）"
    menu_back_item
    print_divider
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_show_system_info || true; pause ;;
      2) option_show_listening_ports || true; pause ;;
      3) option_show_top_processes || true; pause ;;
      4) option_show_common_service_status || true; pause ;;
      5) option_system_cleanup || true; pause ;;
      6) option_restart_ssh_service || true; pause ;;
      7) option_recent_logins || true; pause ;;
      8) auto_shutdown_menu_loop ;;
      9) option_reboot_server || true; pause ;;
      10) dd_reinstall_menu_loop ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。"; pause ;;
    esac
  done
}

ssh_menu_loop() {
  local choice=""
  while true; do
    print_ssh_menu
    prompt_read -p "请输入你的选择: " choice || return 0
    printf '\n'
    case "${choice}" in
      1) option_generate_keypair || true ;;
      2) option_manual_key || true ;;
      3) option_import_github || true ;;
      4) option_import_url || true ;;
      5) option_edit_authorized_keys || true ;;
      6) option_view_local_keys || true ;;
      7) option_view_authorized_keys || true ;;
      8) option_disable_password_login || true ;;
      9) option_enable_password_login || true ;;
      10) ssh_tg_menu_loop; continue ;;
      0) return 0 ;;
      *) warn "无效选项，请重新输入。" ;;
    esac
    pause
  done
}

main_loop() {
  local choice=""
  while true; do
    print_toolbox_menu
    prompt_read -p "请输入你的选择: " choice || exit 0
    printf '\n'
    case "${choice}" in
      1) ssh_menu_loop ;;
      2) option_run_vless_project || true ;;
      3) docker_npm_menu_loop ;;
      4) realm_menu_loop ;;
      5) network_menu_loop ;;
      6) system_tools_menu_loop ;;
      7) option_update_toolbox || true; pause ;;
      8) option_uninstall_toolbox || true; pause ;;
      0) exit 0 ;;
      *) warn "无效选项，请重新输入。"; pause ;;
    esac
  done
}

if [ "${TAOBOX_LIB_ONLY:-0}" != "1" ]; then
  main_loop
fi
MENU
  chmod +x "${TARGET_PATH}"
}

main() {
  write_menu_script
  echo "已安装到: ${TARGET_PATH}"

  if [ "${INSTALL_SHORTCUT}" = "1" ]; then
    install_shortcut "${SHORTCUT_NAME}"
  fi

  if [ "${RUN_AFTER_INSTALL}" = "1" ]; then
    echo "正在启动 TaoBox..."
    if [ ! -t 0 ] && [ -r /dev/tty ] && (: </dev/tty) 2>/dev/null; then
      exec bash "${TARGET_PATH}" </dev/tty
    fi
    exec bash "${TARGET_PATH}"
  fi
}

main
