# WORKDO Team Development & Git Workflow

## Team Ownership Matrix

| Member | Ownership | Primary Directories |
|---|---|---|
| **Jatin** | Architecture, Expo navigation, shared design system, state/API client, final integration | `mobile/src/theme/`, `mobile/src/api/`, `mobile/src/store/`, `mobile/app/_layout.tsx`, `docs/` |
| **Yash** | Customer workflows: home, location map picker, booking + voice/photo + hardware cart, bidding, live tracking, split payments | `mobile/app/(customer)/`, `mobile/src/components/customer/` |
| **Raja** | Worker workflows: KYC registration, online/offline dashboard, 5 km request radar, counter-bid, pickup token, navigation, PIN start, earnings | `mobile/app/(worker)/`, `mobile/src/components/worker/` |
| **Rohit** | FastAPI backend, MySQL 8 SQLAlchemy models, Alembic migrations, JWT/OTP security, matching engine, WebSockets, Razorpay & storage | `backend/app/`, `backend/alembic/` |
| **Satendra** | React Admin Web Dashboard, worker KYC verification, category & hardware inventory management, pickup verification, Pytest & QA | `admin/`, `backend/tests/`, `docs/TESTING_REPORT.md` |

## Branching & Pull Request Protocol

1. Never push directly to `main`.
2. Create feature branches per task:
   - `feat/rohit-auth-matching`
   - `feat/jatin-mobile-design-system`
   - `feat/yash-customer-booking`
   - `feat/raja-worker-radar`
   - `feat/satendra-admin-verification`
3. Any API change must update `docs/API_CONTRACTS.md` and `backend/app/schemas/` before mobile/admin integration.
4. PR requirements before merge:
   - `pytest` passes in `backend/`
   - `npx tsc --noEmit` passes in `mobile/` and `admin/`
   - `npm run build` passes in `admin/`
   - No `.env` or secret material committed.
