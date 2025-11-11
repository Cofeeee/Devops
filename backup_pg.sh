set -euo pipefail


SCRIPT_NAME="$(basename "$0")"
INSTALL_PATH="/usr/local/bin/${SCRIPT_NAME}"

usage() {
  cat <<EOF
Usage: $SCRIPT_NAME -d DEST [--host HOST] [--port PORT] [--user USER] [--db DB] [--keep N] [--install systemd|cron]

Options:
  -d, --dest DIR     корневая директория для бэкапов (обязательная)
  --host HOST        хост PostgreSQL (по умолчанию localhost)
  --port PORT        порт PostgreSQL (по умолчанию 5432)
  --user USER        пользователь PostgreSQL (по умолчанию postgres)
  --db DB            имя базы (по умолчанию postgres)
  --keep N           сколько последних бэкапов хранить (по умолчанию 30)
  --install MODE     установить в систему (systemd или cron)
  -h, --help         показать помощь

Перед запуском можно выставить PGPASSWORD=...
EOF
}

install_systemd() {
  local svc=/etc/systemd/system/backup-pg.service
  local timer=/etc/systemd/system/backup-pg.timer

  cp "$0" "$INSTALL_PATH"
  chmod +x "$INSTALL_PATH"

  cat > "$svc" <<EOF
[Unit]
Description=Backup PostgreSQL

[Service]
Type=oneshot
Environment=PGPASSWORD=apppassword
ExecStart=$INSTALL_PATH -d /backup/pg --user appuser --db appdb --keep 30
EOF

  cat > "$timer" <<EOF
[Unit]
Description=Run PostgreSQL backup every 6 hours

[Timer]
OnCalendar=*-*-* 00/6:00:00
Persistent=true

[Install]
WantedBy=timers.target
EOF

  systemctl daemon-reload
  systemctl enable --now backup-pg.timer
  echo "Installed systemd service+timer for PostgreSQL backup"
}

install_cron() {
  cp "$0" "$INSTALL_PATH"
  chmod +x "$INSTALL_PATH"

  # каждые 6 часов
  (crontab -l 2>/dev/null; echo "0 */6 * * * PGPASSWORD=apppassword $INSTALL_PATH -d /backup/pg --user appuser --db appdb --keep 30") | crontab -
  echo "Installed cron job for PostgreSQL backup"
}

DEST=""
HOST="localhost"
PORT="5432"
USER_PG="postgres"
DB_PG="postgres"
KEEP="30"
INSTALL_MODE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--dest)
      DEST="$2"; shift 2;;
    --host)
      HOST="$2"; shift 2;;
    --port)
      PORT="$2"; shift 2;;
    --user)
      USER_PG="$2"; shift 2;;
    --db)
      DB_PG="$2"; shift 2;;
    --keep)
      KEEP="$2"; shift 2;;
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

# формируем путь: dest/YYYY/MM/DD/HHMMSS
YEAR=$(date +%Y)
MONTH=$(date +%m)
DAY=$(date +%d)
TIME=$(date +%H%M%S)

BACKUP_DIR="${DEST}/${YEAR}/${MONTH}/${DAY}/${TIME}"
mkdir -p "$BACKUP_DIR"

FILE="${BACKUP_DIR}/${DB_PG}.sql.gz"

echo "Creating PostgreSQL backup to $FILE ..."
pg_dump -h "$HOST" -p "$PORT" -U "$USER_PG" "$DB_PG" | gzip > "$FILE"
echo "Done."

# простая ротация: считаем кол-во бэкапов и удаляем старые
# возьмём все .sql.gz и удалим, если больше KEEP
ALL_BACKUPS=($(find "$DEST" -type f -name "*.sql.gz" | sort))
COUNT=${#ALL_BACKUPS[@]}

if (( COUNT > KEEP )); then
  TO_DELETE=$(( COUNT - KEEP ))
  echo "Rotating backups, will delete $TO_DELETE old backups..."
  for f in "${ALL_BACKUPS[@]:0:TO_DELETE}"; do
    rm -f "$f"
    # попытка подчистить пустые директории
    dir="$(dirname "$f")"
    rmdir --parents --ignore-fail-on-non-empty "$dir" 2>/dev/null || true
  done
fi
