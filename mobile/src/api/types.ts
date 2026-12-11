export type UserRole = 'customer' | 'worker' | 'admin' | 'shop_staff';

export interface UserSummary {
  id: string;
  phone: string;
  email?: string | null;
  full_name: string;
  role: UserRole;
  avatar_url?: string | null;
  is_active: boolean;
  is_phone_verified: boolean;
}

export interface Address {
  id: string;
  user_id: string;
  label: string;
  address_line1: string;
  address_line2?: string | null;
  landmark?: string | null;
  city: string;
  state: string;
  postal_code: string;
  latitude: number;
  longitude: number;
  is_default: boolean;
}

export interface ServiceCategory {
  id: string;
  slug: string;
  name: string;
  mode_type: 'INSTANT' | 'DAILY' | 'PRO';
  description: string;
  icon_name: string;
  base_platform_fee: number;
}

export interface ServiceItem {
  id: string;
  category_id: string;
  category_slug: string;
  category_mode: 'INSTANT' | 'DAILY' | 'PRO';
  platform_fee: number;
  name: string;
  slug: string;
  description: string;
  icon_name: string;
  base_price_min: number;
  base_price_max: number;
  estimated_duration_mins: number;
  requires_materials: boolean;
  is_popular: boolean;
  available_workers_count?: number;
}

export interface HardwareProduct {
  id: string;
  shop_id: string;
  sku: string;
  name: string;
  category: string;
  description: string;
  image_url?: string | null;
  unit: string;
  selling_price: number;
  is_active: boolean;
  available_stock: number;
  reserved_stock: number;
}

export interface BookingOffer {
  id: string;
  booking_id: string;
  offered_by_user_id: string;
  offered_by_name?: string | null;
  offered_by_role: 'customer' | 'worker';
  round_number: number;
  offered_labour_price: number;
  message?: string | null;
  status: string;
  created_at: string;
}

export interface BookingDetail {
  id: string;
  booking_code: string;
  customer_id: string;
  customer_name?: string | null;
  customer_phone?: string | null;
  worker_id?: string | null;
  worker_name?: string | null;
  worker_phone?: string | null;
  worker_rating?: number | null;
  service_id: string;
  service_name?: string | null;
  category_mode?: string | null;
  service_address_snapshot: Record<string, any>;
  service_lat: number;
  service_lng: number;
  status: string;
  problem_description: string;
  written_instructions?: string | null;
  preferred_time: string;
  customer_proposed_labour_price: number;
  agreed_labour_price?: number | null;
  material_total_amount: number;
  platform_fee_amount: number;
  total_payable_amount: number;
  job_pin?: string | null;
  distance_km?: number;
  eta_minutes?: number;
  created_at: string;
  attachments: { id: string; attachment_type: string; file_url: string }[];
  voice_notes: { id: string; file_url: string; duration_seconds: number }[];
  offers: BookingOffer[];
  status_history: { id: string; to_status: string; reason?: string | null; created_at: string }[];
  worker_live_location?: {
    latitude: number;
    longitude: number;
    distance_km: number;
    eta_minutes: number;
    area_name?: string | null;
  } | null;
  pickup_token?: {
    token_code: string;
    qr_payload: string;
    status: string;
    order_code: string;
    total_amount: number;
    items: { product_id: string; name: string; unit: string; quantity: number; line_total: number }[];
  } | null;
  payment_summary?: {
    material_amount: number;
    platform_fee_amount: number;
    labour_amount: number;
    online_paid_amount: number;
    online_due_amount: number;
    labour_status: string;
    components: { id: string; component: string; amount: number; payment_method: string; status: string }[];
  } | null;
}
