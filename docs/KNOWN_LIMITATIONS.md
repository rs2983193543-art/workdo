# WORKDO Known Limitations & Third-Party Credential Requirements

Per strict engineering transparency, integrations that require external production credentials or native runtime hardware operate in structured safe sandbox/development modes until live keys are configured in `.env`:

1. **Razorpay Live Checkout**:
   - Backend order creation, HMAC-SHA256 payment signature verification (`/payments/razorpay/verify`), and webhook verification (`/payments/razorpay/webhook`) are implemented.
   - Without `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, and `RAZORPAY_WEBHOOK_SECRET`, `PAYMENT_SANDBOX_MODE=true` creates sandbox orders (`order_sandbox_*`) and validates signatures against the sandbox secret. Native Android/iOS Razorpay Checkout SDK UI requires installing `react-native-razorpay` in a custom Expo Dev Client / EAS build (cannot run inside standard Expo Go).

2. **Firebase Cloud Messaging (FCM)**:
   - Backend stores `users.fcm_token`, persists all notifications in MySQL (`notifications`), pushes real-time events over WebSockets (`/ws`), and provides the FCM dispatch hook (`app/services/notifications.py`).
   - Actual mobile OS background push delivery requires supplying a Firebase service account JSON (`FCM_CREDENTIALS_PATH`), setting `FCM_PROJECT_ID`, `FCM_ENABLED=true`, and adding `google-services.json` / `GoogleService-Info.plist` to `mobile/`.

3. **SMS OTP Delivery**:
   - OTP verification uses hashed, expiring, rate-limited codes (`otp_verifications`). Without an SMS provider (Twilio / MSG91) configured, `APP_ENV=development` uses `OTP_DEV_BYPASS_CODE` (`123456`) and returns `dev_otp_hint` when `DEBUG=true`. In production (`APP_ENV=production`, `DEBUG=false`), an SMS gateway adapter must be wired in `/auth/request-otp`.

4. **Cloud Object Storage (S3 / Cloudinary)**:
   - `STORAGE_BACKEND=cloudinary` is implemented via signed upload requests when Cloudinary credentials are provided.
   - `STORAGE_BACKEND=local` saves uploads to disk (`/uploads`) for local development and single-node Docker volumes. For multi-instance scaling with `STORAGE_BACKEND=s3`, configure an S3/MinIO client (e.g., `boto3`) and `S3_*` credentials.

5. **Google Maps Native & Web Rendering**:
   - Mobile native (`MapLocationPicker.tsx`) uses `react-native-maps`; Google Maps rendering on Android requires a valid `GOOGLE_MAPS_API_KEY` in `mobile/app.json` before prebuilding APK/AAB. Web preview uses `MapLocationPicker.web.tsx` coordinate fallback.

6. **Local Environment Constraints During Verification**:
   - Docker Engine and MySQL 8 server were not installed on the local Windows workstation; therefore, MySQL 8 DDL syntax was verified via Alembic offline SQL compilation (`alembic upgrade head --sql` with `mysql+pymysql`), while live database execution tests ran against SQLite via SQLAlchemy.
