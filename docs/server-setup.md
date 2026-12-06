# Конфигурация devops-vm

## 1. Параметры машины
VirtualBox, Ubuntu Server 26.04.1 LTS arm64, 2 vCPU, 2048 МиБ ОЗУ, VDI 25 ГиБ. Изначальная учётная запись — student. Рабочий инструмент — OpenSSH.

## 2. Сеть
Адаптер 1 — NAT, enp0s8, 10.0.2.15/24. Адаптер 2 — Host-only, HostNetwork, enp0s9, 192.168.56.102/24 по DHCP. Хост — 192.168.56.100. На Mac в /etc/hosts указать актуальный адрес гостя и devops.local. Сверить через ip -br address после восстановления.

## 3. Проброс
Правило labssh привязано к 127.0.0.1. Изначально 2222 → 22, после усиления защиты 2222 → 2222. Псевдоним devops подключается через NAT к 127.0.0.1:2222. Псевдоним devops.local использует адрес Host-only.

## 4. Учётные записи
Из консоли student создать devops с домашним каталогом, оболочкой bash и группой sudo. Сформировать на хосте отдельный ключ Ed25519 ~/.ssh/devops_vm. Открытый ключ разместить в /home/devops/.ssh/authorized_keys. Владелец обоих объектов devops, права каталога 700 и файла 600. Закрытый ключ хранится на хосте. Сверить отпечаток ключа хоста по консоли.

## 5. OpenSSH
Установить openssh-server. Сохранить резервную копию sshd_config. Установить файл ssh-hardening.conf из этого каталога в /etc/ssh/sshd_config.d/00-devops-hardening.conf с правами 644. Проверить sudo sshd -t и sudo sshd -T, отключить ssh.socket, включить и перезапустить ssh.service. В новом терминале проверить ssh devops до закрытия консоли.

## 6. UFW
Установить ufw. Установить default deny incoming и default allow outgoing. Добавить limit 2222/tcp, allow 80/tcp, allow 443/tcp, затем включить UFW. Проверить sudo ufw status verbose.

## 7. Снимки
01-clean-install — исходный этап. 02-keys-configured — вход devops по ключу. 03-ssh-hardened — проверены SSH и UFW.

## 8. Веб-сервер
Установить nginx и rsync. Каталог /var/www/devops-site принадлежит devops:devops. Каталоги имеют режим 755, страницы 644. Создать пару для TLS командой:

    sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout /etc/ssl/private/devops.key -out /etc/ssl/certs/devops.crt -subj /CN=devops.local -addext subjectAltName=DNS:devops.local

Ключ root:root 600, сертификат 644. Установить docs/devops-site.conf в /etc/nginx/sites-available/devops-site, подключить ссылкой из sites-enabled и убрать ссылку default. Выполнить sudo nginx -t и sudo systemctl reload nginx. Скопировать публичный сертификат на хост в ~/devops.crt. Выполнить scripts/deploy.sh --dry-run и затем scripts/deploy.sh. Снимок этапа — 04-nginx-https.

## 9. Контейнеризация
Docker Engine 29.10.1 и плагин Compose установлены из download.docker.com для Ubuntu resolute, архитектура arm64. Добавить devops в группу docker и войти заново. Доставить app/ в /home/devops/app/, исключая .env. В гостевой системе скопировать .env.example в .env с правами 600 и сгенерировать случайный пароль PostgreSQL. Из каталога app выполнить docker compose up -d --build. PostgreSQL доступен приложению по имени db только внутри backend. Том app_db_data хранит данные. Публикация Gunicorn — 127.0.0.1:5000. Обновить конфигурацию Nginx из docs и перечитать после nginx -t. Проверить статическую страницу и /app/health с доверенным сертификатом. Снимок этапа — 05-docker-compose.
