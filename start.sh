#!/bin/bash
set -e

# Инициализация Postgres, если ещё не инициализирован
if [ ! -s "/var/lib/postgresql/data/PG_VERSION" ]; then
  echo "Initializing PostgreSQL data directory..."
  su - postgres -c "/usr/lib/postgresql/14/bin/initdb -D /var/lib/postgresql/data"
fi

# Запускаем PostgreSQL
echo "Starting PostgreSQL..."
su - postgres -c "/usr/lib/postgresql/14/bin/pg_ctl -D /var/lib/postgresql/data -l /var/lib/postgresql/data/logfile start"

# Создаём пользователя/базу, если надо
echo "Configuring PostgreSQL..."
su - postgres -c "psql -tc \"SELECT 1 FROM pg_database WHERE datname='${POSTGRES_DB}'\" | grep -q 1 || createdb ${POSTGRES_DB}"
su - postgres -c "psql -tc \"SELECT 1 FROM pg_roles WHERE rolname='${POSTGRES_USER}'\" | grep -q 1 || psql -c \"CREATE USER ${POSTGRES_USER} WITH PASSWORD '${POSTGRES_PASSWORD}';\""
su - postgres -c "psql -c \"GRANT ALL PRIVILEGES ON DATABASE ${POSTGRES_DB} TO ${POSTGRES_USER};\""

# Запускаем nginx в форграунде
echo "Starting Nginx..."
nginx -g 'daemon off;'
