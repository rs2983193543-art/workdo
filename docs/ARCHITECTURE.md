# WORKDO System Architecture

## 1. Platform Overview

WORKDO is a full-stack local home-service marketplace connecting customers, verified service professionals, an integrated Hardware Hub, and operations administrators.

### Workspace Separation

```text
workdo/
├── backend/              # Python FastAPI REST + WebSocket API, SQLAlchemy models, Alembic, Pytest
├── mobile/               # React Native + Expo + TypeScript + Expo Router + NativeWind + Zustand + React Query
├── admin/                # React + TypeScript + Tailwind CSS + Recharts Admin Web Dashboard
├── docs/                 # Architecture, API contracts, DB schema, setup, testing & Android build guides
├── docker-compose.yml    # MySQL 8 + FastAPI Backend + Admin Web Dashboard
├── .env.example          # Environment configuration template
└── lib/, pubspec.yaml    # Preserved legacy Flutter prototype files
```

## 2. Three-Interface Topology

1. **Unified Mobile Application (`mobile/`)**
   - Customer and Worker interfaces share a unified React Native / Expo codebase, design system (`Warm Minimalist`), and authentication flow.
   - Upon OTP verification (`POST /api/v1/auth/verify-otp`), the backend returns the authenticated `user` (`role: "customer" | "worker" | "admin" | "shop_staff"`).
   - Expo Router (`app/index.tsx` + `AuthContext`/`useAuthStore`) redirects `customer` users to `/(customer)` and `worker` users to `/(worker)`. Users with worker onboarding capabilities can also complete worker registration under `/(worker)/register`.

2. **Admin Web Dashboard (`admin/`)**
   - Separate React + TypeScript SPA built for desktop operations (`super_admin`, `ops_manager`, `verifier`, `finance_admin`, `support_agent`, and `shop_staff` pickup desk).
   - Authenticated via password-based JWT login (`POST /api/v1/auth/admin/login`), enforcing role-based permission checks on every admin endpoint.

3. **FastAPI Backend & Real-Time Engine (`backend/`)**
   - REST API (`/api/v1/...`) + WebSockets (`/ws`) backed by MySQL 8 (`InnoDB`, `utf8mb4`).
   - Background matching scheduler retries unfilled requests and expires stale bookings/offers.

## 3. Core Business State Machine

```text
pending -> matching -> negotiating -> worker_assigned
   -> (if materials ordered) material_pickup_pending -> worker_on_the_way
   -> arrived -> job_started (after 4-digit PIN verified) -> job_completed
```

Cancellation is tracked in `booking_status_history`, releases worker availability if assigned, and avoids leaving orphaned inventory reservations.

## 4. Visual Identity ("Warm Minimalist")

WORKDO uses an original tactile warm palette rather than generic dark/neon gradients:
- **Warm Alabaster (`#FAF7F2`)**: Primary canvas
- **Soft Sand (`#F2ECE1`)**: Secondary containers and quiet surfaces
- **Pure Warm White (`#FFFFFF`)**: Primary structured surfaces with 1px `#E6DFD3` borders
- **Burnt Terracotta (`#D96B43`)**: Primary brand action accent
- **Deep Espresso (`#231F1E`) & Muted Taupe (`#787067`)**: High-contrast typography hierarchy
- **Category Accents**:
  - `INSTANT`: Terracotta tint (`#FCEEE8` / `#D96B43`)
  - `DAILY`: Sage Green tint (`#EBF1EC` / `#4A6B53`)
  - `PRO`: Rich Umber tint (`#EFECE6` / `#5C4D42`)
- **Iconography**: Vector icons only (`lucide-react-native` on mobile, `lucide-react` on admin); zero emoji icons.
