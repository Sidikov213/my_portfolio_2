# Портфолио — sidikovsd.ru

Личный сайт-портфолио Python-разработчика с собственной админкой: проекты, услуги, профиль и входящие заявки редактируются без правки кода, а каждая заявка с сайта сразу приходит в Telegram.

**Сайт:** [sidikovsd.ru](https://sidikovsd.ru) · **Автор:** [Содирхон Сидиков](https://github.com/Sidikov213)

![Next.js](https://img.shields.io/badge/Next.js-16-000000?logo=nextdotjs&logoColor=white)
![React](https://img.shields.io/badge/React-19-20232A?logo=react&logoColor=61DAFB)
![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white)
![Tailwind CSS](https://img.shields.io/badge/Tailwind_CSS-4-06B6D4?logo=tailwindcss&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?logo=fastapi&logoColor=white)
![SQLAlchemy](https://img.shields.io/badge/SQLAlchemy_2-D71F00?logo=sqlalchemy&logoColor=white)

![Главная страница](docs/home.jpg)

## Что есть на сайте

- **Главная** — кто я, ключевые цифры, избранные проекты.
- **Проекты** — карточки с ролью, стеком и результатами, у каждого проекта своя страница.
- **Услуги**, **Обо мне**, **Контакты** с формой заявки.
- Русский и английский язык, светлая и тёмная тема, адаптив под телефон.

![Страница проектов](docs/projects.jpg)

## Админка (`/admin`)

- **Заявки** — входящие с сайта: статус (новая → в работе → готово → архив), приоритет, заметки, отметка «просмотрено».
- **Проекты** — создание и редактирование, загрузка обложек, флаги «на главной», «опубликован», «черновик».
- **Услуги** и **профиль** — тексты, контакты, статус «открыт к работе».
- **Смена пароля** администратора.

Новая заявка дублируется в Telegram-чат (если задан бот в `.env`).

## Архитектура

```
frontend/   Next.js 16 (App Router) — публичный сайт и админка
  src/data/portfolio-content.json   контент сайта
backend/    FastAPI + SQLAlchemy (async) + SQLite
  app/api/routes/   публичное API, авторизация, админ-API, загрузка файлов
  app/services/     уведомления в Telegram, синхронизация контента
scripts/    подготовка VPS и деплой (nginx + systemd)
content/resume/     исходник резюме, PDF собирается scripts/generate_resume_pdf.py
```

- Публичные страницы собираются статически из `portfolio-content.json`, поэтому сайт быстрый и не зависит от API.
- Админка работает через API по JWT. Изменения в админке пишутся в базу и в `portfolio-content.json`.
- Форма заявки и выбор оформления главной обращаются к API напрямую.

### Безопасность

- Пароли — bcrypt, доступ к админке — JWT с ограниченным сроком жизни.
- Ограничение на число неудачных входов с одного IP.
- В production API не запустится со стандартными `SECRET_KEY` и паролем администратора; документация API (`/docs`) там отключена.
- Ссылки проектов принимаются только `http(s)://` или относительные; размер полей заявки ограничен.
- Загрузка — только изображения JPG/PNG/WEBP/GIF до 8 МБ под случайным именем.

## Запуск локально

**Backend** (Python 3.11+):

```bash
cd backend
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env             # Windows: copy .env.example .env
uvicorn app.main:app --reload --port 8000
```

Документация API: http://localhost:8000/docs

**Frontend** (Node.js 20+):

```bash
cd frontend
npm install
npm run dev
```

Сайт: http://localhost:3000 · админка: http://localhost:3000/admin (логин и пароль — `ADMIN_EMAIL` / `ADMIN_PASSWORD` из `backend/.env`).

## Деплой

На чистом Ubuntu-сервере `scripts/provision-server.sh` ставит зависимости, генерирует случайные `SECRET_KEY` и пароль администратора (сохраняется в `/root/portfolio-admin.txt`), собирает фронтенд и настраивает nginx и systemd. Обновление — `scripts/deploy.sh` (локально) или `scripts/deploy-on-server.sh` (на сервере).

**HTTPS и домен.** Когда DNS-запись домена (A-запись `@` и `www`) указывает на сервер, запустите на сервере:

```bash
DOMAIN=sidikovsd.ru EMAIL=you@example.com bash /var/www/portfolio/scripts/enable-https.sh
```

Скрипт проверит DNS, выпустит бесплатный сертификат Let's Encrypt (продлевается сам), включит редирект с HTTP на HTTPS и переключит сайт и API на `https://домен`.

## Лицензия

Код открыт для просмотра как пример работы. Тексты, фотографии и резюме принадлежат автору.
