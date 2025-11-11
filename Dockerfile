FROM ubuntu:22.04

MAINTAINER Fakhrutdinov Ruslan

ENV DEBIAN_FRONTEND=noninteractive \
    POSTGRES_USER=appuser \
    POSTGRES_PASSWORD=apppassword \
    POSTGRES_DB=appdb

WORKDIR /opt/app

RUN apt-get update && \
    apt-get install -y nginx postgresql postgresql-contrib supervisor && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN useradd -m -d /home/appuser -s /bin/bash appuser

COPY index.html /var/www/html/index.html
COPY start.sh /usr/local/bin/start.sh

ADD nginx.conf /etc/nginx/nginx.conf

RUN chmod +x /usr/local/bin/start.sh

VOLUME ["/var/lib/postgresql/data"]

EXPOSE 80 5432

USER root

CMD ["/usr/local/bin/start.sh"]
