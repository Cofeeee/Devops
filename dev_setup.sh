#!/bin/bash

LOGFILE="/var/log/dev_setup.log"
DEVGROUP="dev"

log() {
  local msg="$1"
  echo "$(date '+%F %T') $msg" | tee -a "$LOGFILE"
}

if [ "$EUID" -ne 0 ]; then
  echo "Запусти меня от root (sudo $0 ...)"
  exit 1
fi

TARGET_DIR=""
while getopts "d:" opt; do
  case "$opt" in
    d) TARGET_DIR="$OPTARG" ;;
    *) echo "Использование: $0 [-d /path/to/base]"; exit 1 ;;
  esac
done

if [ -z "$TARGET_DIR" ]; then
  read -rp "Укажи базовый каталог для рабочих директорий: " TARGET_DIR
fi

mkdir -p "$TARGET_DIR"
log "Рабочий каталог: $TARGET_DIR"

if getent group "$DEVGROUP" >/dev/null; then
  log "Группа $DEVGROUP уже существует"
else
  log "Создаю группу $DEVGROUP"
  groupadd "$DEVGROUP"
fi

SUDO_FILE="/etc/sudoers.d/99-$DEVGROUP-nopasswd"
if [ -f "$SUDO_FILE" ]; then
  log "Файл $SUDO_FILE уже есть"
else
  log "Выдаю группе $DEVGROUP права sudo без пароля"
  echo "%$DEVGROUP ALL=(ALL) NOPASSWD:ALL" > "$SUDO_FILE"
  chmod 440 "$SUDO_FILE"
fi

getent passwd | while IFS=: read -r name _ uid gid home shell; do
  if [ "$uid" -ge 1000 ] && [ "$name" != "nobody" ]; then
    log "Обрабатываю пользователя: $name (UID=$uid)"
    usermod -aG "$DEVGROUP" "$name"
    log "  -> добавлен в группу $DEVGROUP"

    user_dir="$TARGET_DIR/${name}_workdir"
    mkdir -p "$user_dir"
    chown "$name":"$name" "$user_dir"
    chmod 660 "$user_dir"

    if command -v setfacl >/dev/null; then
      setfacl -m "g:$DEVGROUP:rX" "$user_dir"
      log "  -> выданы ACL для группы $DEVGROUP (rX)"
    else
      log "  -> setfacl не найден, ACL не выданы. Установи пакет acl."
    fi

    log "  -> директория: $user_dir"
  fi
done

log "Готово."
EOF
