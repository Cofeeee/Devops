set -euo pipefail

SCRIPT_NAME="$(basename "$0")"
INSTALL_PATH="/usr/local/bin/${SCRIPT_NAME}"

usage() {
  cat <<EOF
Usage: $SCRIPT_NAME [-s SOURCE] [-c CONFIG] -d DEST [--install systemd|cron]

Options:
  -s, --source PATH     одиночная директория/файл для бэкапа
  -c, --config FILE     конфигурационный файл со списком целей
  -d, --dest DIR        куда класть архивы
  --install MODE        установить в систему (systemd или cron)
  -h, --help            показать помощь

Формат конфигурационного файла (простой):
TARGETS="/etc/nginx;/var/www;/home/user/docs"
EOF
}

install_systemd() {
  local svc=/etc/systemd/system/backup-files.service
  local timer=/etc/systemd/system/backup-files.timer

  # копируем себя
  cp "$0" "$INSTALL_PATH"
  chmod +x "$INSTALL_PATH"

  cat > "$svc" <<EOF
[Unit]
Description=Backup files

[Service]
Type=oneshot
ExecStart=$INSTALL_PATH -c /etc/backup-files.conf -d /backup/files
EOF

  cat > "$timer" <<EOF
[Unit]
Description=Run backup files daily

[Timer]
OnCalendar=daily
Persistent=true

[Install]
WantedBy=timers.target
EOF

  systemctl daemon-reload
  systemctl enable --now backup-files.timer
  echo "Installed systemd service+timer. Config: /etc/backup-files.conf"
}

install_cron() {
  # копируем себя
  cp "$0" "$INSTALL_PATH"
  chmod +x "$INSTALL_PATH"

  # раз в день в 03:00
  (crontab -l 2>/dev/null; echo "0 3 * * * $INSTALL_PATH -c /etc/backup-files.conf -d /backup/files") | crontab -
  echo "Installed cron job. Config: /etc/backup-files.conf"
}

# парсим аргументы
SOURCE=""
CONFIG=""
DEST=""
INSTALL_MODE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -s|--source)
      SOURCE="$2"; shift 2;;
    -c|--config)
      CONFIG="$2"; shift 2;;
    -d|--dest)
      DEST="$2"; shift 2;;
    --install)
      INSTALL_MODE="$2"; shift 2;;
    -h|--help)
      usage; exit 0;;
    *)
      echo "Unknown arg: $1"; usage; exit 1;;
  esac
done

if [[ -n "$INSTALL_MODE" ]]; then
  if [[ "$INSTALL_MODE" == "systemd" ]]; then
    install_systemd
  elif [[ "$INSTALL_MODE" == "cron" ]]; then
    install_cron
  else
    echo "Unknown install mode: $INSTALL_MODE"
    exit 1
  fi
  exit 0
fi

if [[ -z "$DEST" ]]; then
  echo "Destination (-d) is required"
  exit 1
fi

mkdir -p "$DEST"

# собираем цели
TARGETS=()

if [[ -n "$SOURCE" ]]; then
  TARGETS+=("$SOURCE")
fi

if [[ -n "$CONFIG" ]]; then
  # shellcheck source=/dev/null
  source "$CONFIG"
  # ожидаем, что в конфиге переменная TARGETS="...;..."
  IFS=";" read -r -a cfg_targets <<< "${TARGETS:-}"
  for t in "${cfg_targets[@]}"; do
    [[ -n "$t" ]] && TARGETS+=("$t")
  done
fi

if [[ ${#TARGETS[@]} -eq 0 ]]; then
  echo "No targets specified"
  exit 1
fi

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
ARCHIVE="${DEST}/files_backup_${TIMESTAMP}.tar.gz"

tar -czf "$ARCHIVE" "${TARGETS[@]}"
echo "Backup created: $ARCHIVE"
