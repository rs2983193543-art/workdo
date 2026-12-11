# WORKDO MySQL 8 Database Schema

All media assets (photos, KYC documents, voice notes) are stored outside MySQL (local object store in dev, S3-compatible or Cloudinary in production) and referenced via `file_url` and `storage_key`.

## Core Tables (33 Total)

| Domain | Tables |
|---|---|
| Identity & Profiles | `users`, `customer_profiles`, `worker_profiles`, `worker_documents`, `admin_users`, `otp_verifications`, `refresh_tokens`, `favourite_workers` |
| Services & Location | `service_categories`, `services`, `worker_services`, `worker_availability`, `worker_locations`, `addresses` |
| Bookings & Negotiation | `bookings`, `booking_attachments`, `voice_notes`, `booking_offers`, `booking_status_history` |
| Hardware Hub | `hardware_shops`, `products`, `inventory`, `material_orders`, `material_order_items`, `pickup_tokens`, `additional_material_requests` |
| Payments & Trust | `payments`, `payment_transactions`, `notifications`, `reviews`, `complaints`, `audit_logs`, `platform_settings` |

## Key Constraints & Integrity Guarantees

1. **Atomic Inventory**: `inventory.available_stock >= 0` enforced via `CHECK` constraint and atomic conditional `UPDATE` inside SQLAlchemy transactions (`available_stock >= qty`).
2. **Single Worker Assignment**: `bookings.worker_id` acceptance uses atomic conditional `UPDATE` (`WHERE id = :id AND worker_id IS NULL AND status IN (...)`) so concurrent workers cannot claim the same booking.
3. **15-Second Voice Note Limit**: `voice_notes.duration_seconds` enforced both in Pydantic (`le=15`) and DB `CHECK (duration_seconds > 0 AND duration_seconds <= 15)`.
4. **Secure Job PIN**: `bookings.job_pin_hash` stores a salted HMAC-SHA256 digest; `bookings.job_pin_encrypted` stores an authenticated cipher only decrypted for the authenticated booking customer prior to job start.
5. **Payment Component Separation**: `payments` records separate rows for `material`, `platform_fee`, `labour`, and `additional_material`, each backed by `payment_transactions` and unique `idempotency_key` / `webhook_event_id`.
