#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "$0")/.." && pwd)

# The list is in startup order. Shutdown uses the reverse order.
vms=(
  ms-cp:control-plane.yaml
  ms-worker-1:worker-1.yaml
  ms-worker-2:worker-2.yaml
  ms-gpu:worker-gpu.yaml
)

usage() {
  printf 'Usage: %s {up|down|status}\n' "$0"
}

vm_status() {
  limactl list --format '{{.Name}} {{.Status}}' |
    awk -v instance="$1" '$1 == instance { print $2 }'
}

start_vm() {
  local name=$1 config=$2 status
  status=$(vm_status "$name")

  case "$status" in
    Running) printf '%s is already running.\n' "$name" ;;
    '') limactl start --tty=false --name="$name" "$config" ;;
    *) limactl start --tty=false "$name" ;;
  esac
}

stop_vm() {
  local name=$1 status
  status=$(vm_status "$name")

  case "$status" in
    '') printf '%s has not been created.\n' "$name" ;;
    Stopped) printf '%s is already stopped.\n' "$name" ;;
    *) limactl stop "$name" ;;
  esac
}

if [[ $# -ne 1 ]]; then
  usage >&2
  exit 2
fi

case "$1" in
  up)
    for vm in "${vms[@]}"; do
      start_vm "${vm%%:*}" "$repo_root/vm/${vm#*:}"
    done
    ;;
  down)
    for ((index = ${#vms[@]} - 1; index >= 0; index--)); do
      stop_vm "${vms[index]%%:*}"
    done
    ;;
  status)
    printf '%-15s %s\n' 'VM' 'STATUS'
    for vm in "${vms[@]}"; do
      name=${vm%%:*}
      status=$(vm_status "$name")
      printf '%-15s %s\n' "$name" "${status:-Not created}"
    done
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac
