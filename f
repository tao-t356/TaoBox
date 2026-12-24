#!/usr/bin/env bash

set -euo pipefail

REPO_SLUG="tao-t356/TaoBox"
TS="$(date +%s)"
API_URL="https://api.github.com/repos/${REPO_SLUG}/contents/bootstrap-vps.sh?ref=main&ts=${TS}"
RAW_URL="https://raw.githubusercontent.com/${REPO_SLUG}/main/bootstrap-vps.sh?ts=${TS}"

tmp_script="$(mktemp)"
cleanup() {
  rm -f "${tmp_script}"
}
trap cleanup EXIT

download_ok=0

if command -v curl >/dev/null 2>&1; then
  if curl -fsSL \
    -H "Accept: application/vnd.github.raw" \
    -H "Cache-Control: no-cache" \
    "${API_URL}" -o "${tmp_script}" \
    && [ -s "${tmp_script}" ] && bash -n "${tmp_script}" >/dev/null 2>&1; then
    download_ok=1
  elif curl -fsSL -H "Cache-Control: no-cache" "${RAW_URL}" -o "${tmp_script}" \
    && [ -s "${tmp_script}" ] && bash -n "${tmp_script}" >/dev/null 2>&1; then
    download_ok=1
  fi
elif command -v wget >/dev/null 2>&1; then
  if wget -qO "${tmp_script}" \
    --header="Accept: application/vnd.github.raw" \
    --header="Cache-Control: no-cache" \
    "${API_URL}" \
    && [ -s "${tmp_script}" ] && bash -n "${tmp_script}" >/dev/null 2>&1; then
    download_ok=1
  elif wget -qO "${tmp_script}" --header="Cache-Control: no-cache" "${RAW_URL}" \
    && [ -s "${tmp_script}" ] && bash -n "${tmp_script}" >/dev/null 2>&1; then
    download_ok=1
  fi
else
  echo "未找到 curl 或 wget，请先安装其中之一后重试。" >&2
  exit 1
fi

if [ "${download_ok}" -ne 1 ]; then
  echo "下载 TaoBox 安装器失败或脚本校验未通过。" >&2
  exit 1
fi

if [ ! -t 0 ] && [ -r /dev/tty ] && (: </dev/tty) 2>/dev/null; then
  bash "${tmp_script}" "$@" </dev/tty
else
  bash "${tmp_script}" "$@"
fi
