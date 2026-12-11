# WORKDO Setup & Execution Guide

## 1. Environment Configuration

Copy the root template and fill in any real third-party credentials when moving beyond sandbox/dev mode:

```bash
cp .env.example .env
```

Never commit `.env` files to version control.

## 2. Option A — Docker Compose (MySQL 8 + FastAPI + Admin Web)

```bash
docker compose up --build
```

Services started:
- **MySQL 8.0**: `localhost:3306` (`workdo_db`)
- **FastAPI Backend**: `http://localhost:8000` (Swagger OpenAPI docs at `http://localhost:8000/docs`)
- **Admin Web Console**: `http://localhost:5173`

## 3. Option B — Local Development Without Docker

### Backend (`backend/`)

```bash
cd backend
python -m venv .venv
# Windows PowerShell:
.\.venv\Scripts\Activate.ps1
# macOS/Linux:
# source .venv/bin/activate

pip install -r requirements.txt
alembic upgrade head
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

> By default in `.env.example`, `DATABASE_URL` falls back to local SQLite (`workdo_dev.db`) if local MySQL is not running. Set `DATABASE_URL=mysql+pymysql://workdo_user:password@localhost:3306/workdo_db?charset=utf8mb4` for MySQL 8.

### Admin Web Dashboard (`admin/`)

```bash
cd admin
npm install
npm run dev
```

Open `http://localhost:5173`.

### Mobile App (`mobile/`)

```bash
cd mobile
npm install
npx expo start
```

- Android Emulator API base automatically resolves `http://10.0.2.2:8000/api/v1` unless `EXPO_PUBLIC_API_URL` is explicitly set in `mobile/.env` for physical devices (e.g. `http://192.168.1.50:8000/api/v1`).

## 4. Seeded Development Accounts

| Role | Identifier | Credentials / Notes |
|---|---|---|
| Super Admin | `admin@workdo.in` | Password: `Admin@Workdo2026` |
| Hardware Hub Staff | `hubstaff@workdo.in` | Password: `Staff@Workdo2026` |
| Customer | `+919900112233` | Dev OTP: `123456` (Aarav Verma) |
| Verified Plumber | `+919826299887` | Dev OTP: `123456` (Rameshwar Sharma) |
| Verified Electrician | `+919826288776` | Dev OTP: `123456` (Manoj Kushwah) |
| Verified Maid/Cook | `+919826277665` | Dev OTP: `123456` (Sunita Devi) |
| Verified Civil Eng/Painter | `+919826266554` | Dev OTP: `123456` (Vivek Tiwari) |
