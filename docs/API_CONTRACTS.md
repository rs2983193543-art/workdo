# WORKDO Shared API Contracts (`/api/v1`)

This contract aligns **Jatin** (architecture/shared mobile), **Yash** (customer app), **Raja** (worker app), **Rohit** (FastAPI backend), and **Satendra** (admin dashboard/QA).

All authenticated requests send `Authorization: Bearer <access_token>`.

## 1. Auth & Profile (`/auth`)
- `POST /auth/request-otp` — `{ phone, purpose: "login" | "register" | "worker_register", role?: "customer" | "worker" }`
- `POST /auth/verify-otp` — `{ phone, otp, full_name?, role? }` → `{ access_token, refresh_token, token_type, user }`
- `POST /auth/admin/login` — `{ email, password }` → `{ access_token, refresh_token, user, admin_profile }`
- `POST /auth/refresh` — `{ refresh_token }` → `{ access_token, refresh_token }`
- `POST /auth/logout` — `{ refresh_token? }`
- `GET /auth/me` — returns current user + role profile (`customer_profile`, `worker_profile`, or `admin_profile`)
- `PATCH /auth/me` — update `full_name`, `email`, `avatar_url`, `fcm_token`, `preferred_language`

## 2. Addresses & Location (`/addresses`)
- `GET /addresses` — list saved addresses for current user
- `POST /addresses` — `{ label, address_line1, address_line2?, landmark?, city, state, postal_code, latitude, longitude, is_default }`
- `PATCH /addresses/{id}` — update / set default
- `DELETE /addresses/{id}` — remove saved address

## 3. Catalog & Services (`/services`)
- `GET /services/categories` — list `INSTANT`, `DAILY`, `PRO` categories
- `GET /services` — filter by `?category_slug=&search=&popular=`
- `GET /services/{id}` — service details + nearby verified worker count
- `GET /workers/nearby` — `?latitude=&longitude=&radius_km=5&category_slug=&service_id=`

## 4. Bookings, Media & Negotiation (`/bookings`)
- `POST /bookings` — create booking + optional initial material cart + initial `customer_proposed_labour_price`, triggers matching radar
- `GET /bookings` — role-scoped list (`status` filter)
- `GET /bookings/{id}` — full detail (includes `job_pin` **only** when `user.id == booking.customer_id` and status is active before completion; never exposed to workers or public)
- `POST /bookings/{id}/attachments` — multipart upload for `problem_photo` or `completion_photo`
- `POST /bookings/{id}/voice-notes` — multipart audio upload (`duration_seconds <= 15`)
- `POST /bookings/{id}/offers` — submit offer or counter-bid `{ offered_labour_price, message? }`
- `POST /bookings/{id}/offers/{offer_id}/accept` — accept pending offer (atomic worker assignment if customer accepts worker offer, or price lock)
- `POST /bookings/{id}/offers/{offer_id}/reject` — reject pending offer
- `POST /bookings/{id}/cancel` — cancel booking with `{ reason }`
- `POST /bookings/{id}/reviews` — customer rates completed booking `{ rating: 1..5, comment?, tags? }`
- `POST /bookings/{id}/complaints` — submit support complaint / dispute

## 5. Worker Workflows (`/worker`)
- `POST /worker/register` — create/update worker profile, skills (`service_ids`), bank/UPI details, area
- `POST /worker/documents` — multipart upload KYC docs (`aadhaar`, `pan`, `police_verification`, `skill_certificate`, `selfie`)
- `GET /worker/dashboard` — availability, earnings summary, today/upcoming/completed counts, active jobs
- `POST /worker/availability` — toggle `{ is_online, status? }`
- `POST /worker/location` — update live GPS `{ latitude, longitude, heading?, speed_kmh?, area_name? }` (also broadcasts on WS to active booking customer)
- `GET /worker/radar` — nearby open requests within configurable matching radius (`5 km` default) matching worker skills & verified online state
- `POST /worker/bookings/{id}/accept` — atomic accept at customer's proposed price (prevents race conditions)
- `POST /worker/bookings/{id}/counter-offer` — suggest counter labour price
- `POST /worker/bookings/{id}/reject` — decline radar request
- `POST /worker/bookings/{id}/arrive` — mark arrived at customer location
- `POST /worker/bookings/{id}/verify-pin` — verify 4-digit customer job-start PIN (`{ pin }`) -> starts job
- `POST /worker/bookings/{id}/complete` — complete job `{ completion_notes?, labour_payment_method: "cash" | "upi_direct", labour_paid?: bool }`
- `GET /worker/earnings` — daily/monthly breakdown, cash vs UPI stats, completed history

## 6. Hardware Hub (`/hardware`)
- `GET /hardware/shops` — list active shops (seeded with Gwalior Central Hardware Hub)
- `GET /hardware/products` — search & filter by `category`, `search`, `shop_id`, `in_stock_only`
- `GET /hardware/products/{id}` — product + current inventory
- `GET /hardware/orders` — customer/worker/shop order history
- `POST /hardware/bookings/{id}/additional-materials` — worker submits additional material request
- `POST /hardware/additional-materials/{request_id}/approve` — customer approves & creates order (transactional stock deduction)
- `POST /hardware/additional-materials/{request_id}/reject` — customer rejects request
- `GET /hardware/pickups/{booking_id}` — pickup token & ordered materials list
- `POST /hardware/pickups/{token_code}/worker-confirm` — worker marks material received at shop
- `POST /hardware/pickups/{token_code}/verify` — **shop_staff / admin only** verifies token and completes pickup -> transitions booking to `worker_on_the_way`

## 7. Payments (`/payments`)
- `GET /payments/bookings/{booking_id}` — itemized split breakdown (`material`, `platform_fee`, `labour`, `additional_material`)
- `POST /payments/razorpay/order` — create Razorpay order for online components (`material` + `platform_fee` + `additional_material`) with `idempotency_key`
- `POST /payments/razorpay/verify` — verify Razorpay HMAC-SHA256 `razorpay_order_id`, `razorpay_payment_id`, `razorpay_signature`
- `POST /payments/razorpay/webhook` — verify `X-Razorpay-Signature` header & deduplicate via `webhook_event_id`
- `POST /payments/bookings/{booking_id}/labour` — record worker labour payment (`cash` or `upi_direct`), generate `upi://pay?...` URI when `upi_direct`

## 8. Notifications & Favourites (`/notifications`, `/customers`)
- `GET /notifications` / `POST /notifications/{id}/read`
- `GET /customers/favourites` / `POST /customers/favourites/{worker_user_id}` / `DELETE /customers/favourites/{worker_user_id}`

## 9. Admin Dashboard (`/admin`)
- `GET /admin/analytics` — totals, revenue split, booking distribution, charts data
- `GET /admin/users` / `PATCH /admin/users/{id}/status`
- `GET /admin/workers/verifications` / `POST /admin/workers/{worker_profile_id}/verify`
- `GET /admin/categories` / `POST /admin/categories` / `POST /admin/services` / `PATCH /admin/services/{id}`
- `GET /admin/hardware/products` / `POST /admin/hardware/products` / `PATCH /admin/hardware/products/{id}/stock`
- `GET /admin/hardware/orders` / `GET /admin/hardware/pickups`
- `GET /admin/bookings` / `POST /admin/bookings/{id}/assign` / `POST /admin/bookings/{id}/retry-matching`
- `GET /admin/payments`
- `GET /admin/settings` / `PATCH /admin/settings` (platform fees, matching radius, expiry, retries)
- `GET /admin/complaints` / `PATCH /admin/complaints/{id}`
- `GET /admin/audit-logs`

## 10. WebSocket Channels (`/ws`)
Connect with `ws://host/ws?token=<access_token>`.
- Server pushes structured JSON events:
  - `booking.radar_new`: eligible nearby workers receive new request
  - `booking.offer_received`: customer/worker notified of new bid/counter-bid
  - `booking.status_changed`: booking state updates (`worker_assigned`, `material_pickup_pending`, `worker_on_the_way`, `arrived`, `job_started`, `job_completed`, `cancelled`)
  - `worker.location_updated`: live lat/lng/ETA pushed to customer tracking active booking
  - `hardware.pickup_verified`: customer & worker notified when shop staff verifies pickup
  - `hardware.additional_requested`: customer notified of worker extra material request
  - `payment.updated`: payment status update
- Client can also send `{ "type": "ping" }` or `{ "type": "subscribe_booking", "booking_id": "..." }` or `{ "type": "location_update", "latitude": ..., "longitude": ... }`.
