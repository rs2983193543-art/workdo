# WORKDO — Full-Stack Hyperlocal Home-Service Marketplace

> **Note on Existing Workspace Files**: The original Flutter prototype files (`lib/`, `pubspec.yaml`, `firebase.json`, `vercel.json`) remain preserved untouched at the repository root. The production full-stack WORKDO platform lives in clearly separated top-level modules: `backend/`, `mobile/`, `admin/`, and `docs/`.

## Architecture & Modules

| Module | Tech Stack | Purpose |
|---|---|---|
| `backend/` | Python 3.12+, FastAPI, SQLAlchemy 2.0, Pydantic v2, Alembic, PyJWT, bcrypt, WebSockets | Core REST API, MySQL 8 ORM & migrations, 5 km matching radar, Hardware Hub stock/pickup engine, 4-digit PIN security, Razorpay signature & webhook verification |
| `mobile/` | React Native, Expo SDK 58, TypeScript, Expo Router, NativeWind v4, React Query, Zustand | Unified Customer + Worker mobile app with role-based redirection, 15s voice notes (`expo-audio`), photo uploads, interactive map, real-time bidding, pickup token flow, live tracking, split payments |
| `admin/` | React 18, TypeScript, Vite, Tailwind CSS, Recharts, Lucide React | Role-based Admin & Hardware Hub Pickup Desk web console |
| `docs/` | Markdown | Architecture, API Contracts, MySQL Schema, Team Workflow, Setup Guide, Android Build Guide, Testing Report, Known Limitations |
| `docker-compose.yml` | Docker + MySQL 8.0 + FastAPI + Nginx | Single-command containerized backend, MySQL 8 database, and Admin web server |

## Quick Start

See [SETUP_GUIDE.md](docs/SETUP_GUIDE.md) for local and Docker setup instructions, seeded test accounts, and environment configuration (`.env.example`).

## Key Features Implemented

1. **Dual-Role Mobile Application (`mobile/`)**: Single Expo app routing Customers (`/(customer)`) and Workers (`/(worker)`) by authenticated role.
2. **Service Modes**: `INSTANT` (urgent repairs), `DAILY` (maids, cooks, housekeeping), and `PRO` (painters, engineers).
3. **15-Second Voice & Photo Problem Capture**: Client-enforced 15s `expo-audio` recording with playback preview + backend `duration_seconds <= 15` DB & Pydantic validation; disk/Cloudinary media storage (no blobs in MySQL).
4. **Integrated Hardware Hub**: Transactional `available_stock` deduction, over-stock rejection, pickup token generation (`PKP-XXXXXX`), worker arrival confirmation, and exclusive shop-staff/admin pickup verification before worker dispatch.
5. **5 km Matching Radar & Counter-Bidding**: Distance filtering (`haversine_km`), verified+online worker gating, atomic single-winner acceptance (`409 Conflict` on race), round-based negotiation offers, and background retry/expiry sweep.
6. **Secure Job-Start 4-Digit PIN**: HMAC-hashed storage + customer-only encrypted reveal, attempt limit (5 max + 15 min lockout), expiry, and endpoint rate limiting.
7. **Split Payments**: Separate ledger records for `material`, `platform_fee`, `additional_material` (Razorpay order + HMAC signature + webhook idempotency) and worker `labour` (Cash or Direct UPI deep-link).
