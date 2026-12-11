import { apiRequest } from './client';
import { Address, BookingDetail, HardwareProduct, ServiceCategory, ServiceItem } from './types';

export const workdoApi = {
  requestOtp: (phone: string, purpose: 'login' | 'register' | 'worker_register', role: 'customer' | 'worker') =>
    apiRequest<{ message: string; expires_in_seconds: number; dev_otp_hint?: string | null }>('/auth/request-otp', {
      method: 'POST',
      body: JSON.stringify({ phone, purpose, role }),
    }),

  verifyOtp: (phone: string, otp: string, role?: 'customer' | 'worker', full_name?: string) =>
    apiRequest<any>('/auth/verify-otp', {
      method: 'POST',
      body: JSON.stringify({ phone, otp, role, full_name }),
    }),

  updateMe: (payload: Record<string, any>) =>
    apiRequest<any>('/auth/me', { method: 'PATCH', body: JSON.stringify(payload) }),

  getAddresses: () => apiRequest<Address[]>('/auth/addresses'),
  createAddress: (payload: Partial<Address>) =>
    apiRequest<Address>('/auth/addresses', { method: 'POST', body: JSON.stringify(payload) }),
  deleteAddress: (id: string) => apiRequest(`/auth/addresses/${id}`, { method: 'DELETE' }),

  getCategories: () => apiRequest<ServiceCategory[]>('/services/categories'),
  getServices: (params?: { category_slug?: string; search?: string; popular?: boolean }) => {
    const qs = new URLSearchParams();
    if (params?.category_slug) qs.set('category_slug', params.category_slug);
    if (params?.search) qs.set('search', params.search);
    if (params?.popular) qs.set('popular', 'true');
    const q = qs.toString();
    return apiRequest<ServiceItem[]>(`/services${q ? `?${q}` : ''}`);
  },
  getServiceDetail: (id: string) => apiRequest<ServiceItem>(`/services/${id}`),
  getNearbyWorkers: (lat: number, lng: number, radiusKm = 5, categorySlug?: string) => {
    const qs = new URLSearchParams({
      latitude: String(lat),
      longitude: String(lng),
      radius_km: String(radiusKm),
    });
    if (categorySlug) qs.set('category_slug', categorySlug);
    return apiRequest<any[]>(`/workers/nearby?${qs.toString()}`);
  },

  getHardwareProducts: (params?: { category?: string; search?: string; in_stock_only?: boolean }) => {
    const qs = new URLSearchParams();
    if (params?.category) qs.set('category', params.category);
    if (params?.search) qs.set('search', params.search);
    if (params?.in_stock_only) qs.set('in_stock_only', 'true');
    const q = qs.toString();
    return apiRequest<HardwareProduct[]>(`/hardware/products${q ? `?${q}` : ''}`);
  },
  getHardwareOrders: (bookingId?: string) =>
    apiRequest<any[]>(`/hardware/orders${bookingId ? `?booking_id=${bookingId}` : ''}`),

  createBooking: (payload: any) =>
    apiRequest<BookingDetail>('/bookings', { method: 'POST', body: JSON.stringify(payload) }),
  getBookings: (statusFilter?: string) =>
    apiRequest<BookingDetail[]>(`/bookings${statusFilter ? `?status_filter=${statusFilter}` : ''}`),
  getBooking: (id: string) => apiRequest<BookingDetail>(`/bookings/${id}`),
  cancelBooking: (id: string, reason: string) =>
    apiRequest<BookingDetail>(`/bookings/${id}/cancel`, {
      method: 'POST',
      body: JSON.stringify({ reason }),
    }),

  uploadBookingPhoto: async (bookingId: string, uri: string, attachmentType: 'problem_photo' | 'completion_photo') => {
    const form = new FormData();
    form.append('attachment_type', attachmentType);
    form.append('file', {
      uri,
      name: `photo_${Date.now()}.jpg`,
      type: 'image/jpeg',
    } as any);
    return apiRequest<any>(`/bookings/${bookingId}/attachments`, { method: 'POST', body: form });
  },

  uploadVoiceNote: async (bookingId: string, uri: string, durationSeconds: number) => {
    const form = new FormData();
    form.append('duration_seconds', String(Math.min(15, Math.max(1, Math.round(durationSeconds)))));
    form.append('file', {
      uri,
      name: `voice_${Date.now()}.m4a`,
      type: 'audio/m4a',
    } as any);
    return apiRequest<any>(`/bookings/${bookingId}/voice-notes`, { method: 'POST', body: form });
  },

  submitOffer: (bookingId: string, offered_labour_price: number, message?: string) =>
    apiRequest<any>(`/bookings/${bookingId}/offers`, {
      method: 'POST',
      body: JSON.stringify({ offered_labour_price, message }),
    }),
  acceptOffer: (bookingId: string, offerId: string) =>
    apiRequest<BookingDetail>(`/bookings/${bookingId}/offers/${offerId}/accept`, { method: 'POST' }),
  rejectOffer: (bookingId: string, offerId: string) =>
    apiRequest<any>(`/bookings/${bookingId}/offers/${offerId}/reject`, { method: 'POST' }),
  submitReview: (bookingId: string, rating: number, comment?: string) =>
    apiRequest<any>(`/bookings/${bookingId}/reviews`, {
      method: 'POST',
      body: JSON.stringify({ rating, comment }),
    }),
  submitComplaint: (bookingId: string, subject: string, description: string) =>
    apiRequest<any>(`/bookings/${bookingId}/complaints`, {
      method: 'POST',
      body: JSON.stringify({ booking_id: bookingId, subject, description }),
    }),

  // Payments
  getBookingPayments: (bookingId: string) => apiRequest<any>(`/payments/bookings/${bookingId}`),
  createRazorpayOrder: (booking_id: string, components: string[], idempotency_key: string) =>
    apiRequest<any>('/payments/razorpay/order', {
      method: 'POST',
      body: JSON.stringify({ booking_id, components, idempotency_key }),
    }),
  verifyRazorpayPayment: (payload: {
    booking_id: string;
    razorpay_order_id: string;
    razorpay_payment_id: string;
    razorpay_signature: string;
  }) => apiRequest<any>('/payments/razorpay/verify', { method: 'POST', body: JSON.stringify(payload) }),
  recordLabourPayment: (
    bookingId: string,
    payment_method: 'cash' | 'upi_direct',
    idempotency_key: string,
    confirm_received = false
  ) =>
    apiRequest<any>(`/payments/bookings/${bookingId}/labour`, {
      method: 'POST',
      body: JSON.stringify({ payment_method, idempotency_key, confirm_received }),
    }),

  // Additional materials & pickups
  getBookingAdditionalMaterials: (bookingId: string) =>
    apiRequest<any[]>(`/hardware/bookings/${bookingId}/additional-materials`),
  approveAdditionalMaterial: (requestId: string) =>
    apiRequest<any>(`/hardware/additional-materials/${requestId}/approve`, { method: 'POST' }),
  rejectAdditionalMaterial: (requestId: string) =>
    apiRequest<any>(`/hardware/additional-materials/${requestId}/reject`, { method: 'POST' }),
  getBookingPickups: (bookingId: string) => apiRequest<any[]>(`/hardware/pickups/${bookingId}`),

  // Notifications & Favourites
  getNotifications: () => apiRequest<any[]>('/notifications'),
  markNotificationRead: (id: string) => apiRequest(`/notifications/${id}/read`, { method: 'POST' }),
  getFavourites: () => apiRequest<any[]>('/customers/favourites'),
  toggleFavourite: async (workerUserId: string, isFav: boolean) =>
    apiRequest(`/customers/favourites/${workerUserId}`, { method: isFav ? 'DELETE' : 'POST' }),

  // Worker endpoints
  registerWorker: (payload: any) =>
    apiRequest<any>('/worker/register', { method: 'POST', body: JSON.stringify(payload) }),
  uploadWorkerDocument: async (docType: string, docNumberMasked: string, uri: string) => {
    const form = new FormData();
    form.append('doc_type', docType);
    if (docNumberMasked) form.append('document_number_masked', docNumberMasked);
    form.append('file', {
      uri,
      name: `kyc_${docType}_${Date.now()}.jpg`,
      type: 'image/jpeg',
    } as any);
    return apiRequest<any>('/worker/documents', { method: 'POST', body: form });
  },
  getWorkerDashboard: () => apiRequest<any>('/worker/dashboard'),
  setWorkerAvailability: (is_online: boolean) =>
    apiRequest<any>('/worker/availability', { method: 'POST', body: JSON.stringify({ is_online }) }),
  updateWorkerLocation: (latitude: number, longitude: number, area_name?: string) =>
    apiRequest<any>('/worker/location', {
      method: 'POST',
      body: JSON.stringify({ latitude, longitude, area_name }),
    }),
  getWorkerRadar: () => apiRequest<BookingDetail[]>('/worker/radar'),
  acceptRadarBooking: (bookingId: string) =>
    apiRequest<BookingDetail>(`/worker/bookings/${bookingId}/accept`, { method: 'POST' }),
  counterOfferBooking: (bookingId: string, offered_labour_price: number, message?: string) =>
    apiRequest<any>(`/worker/bookings/${bookingId}/counter-offer`, {
      method: 'POST',
      body: JSON.stringify({ offered_labour_price, message }),
    }),
  rejectRadarBooking: (bookingId: string) =>
    apiRequest<any>(`/worker/bookings/${bookingId}/reject`, { method: 'POST' }),
  workerConfirmPickup: (tokenCode: string) =>
    apiRequest<any>(`/hardware/pickups/${encodeURIComponent(tokenCode)}/worker-confirm`, { method: 'POST' }),
  markEnRoute: (bookingId: string) =>
    apiRequest<BookingDetail>(`/worker/bookings/${bookingId}/en-route`, { method: 'POST' }),
  markArrived: (bookingId: string) =>
    apiRequest<BookingDetail>(`/worker/bookings/${bookingId}/arrive`, { method: 'POST' }),
  verifyJobPin: (bookingId: string, pin: string) =>
    apiRequest<BookingDetail>(`/worker/bookings/${bookingId}/verify-pin`, {
      method: 'POST',
      body: JSON.stringify({ pin }),
    }),
  requestAdditionalMaterials: (bookingId: string, items: { product_id: string; quantity: number }[], reason: string) =>
    apiRequest<any>(`/hardware/bookings/${bookingId}/additional-materials`, {
      method: 'POST',
      body: JSON.stringify({ items, reason }),
    }),
  completeJob: (
    bookingId: string,
    payload: { completion_notes?: string; labour_payment_method: 'cash' | 'upi_direct'; labour_paid: boolean }
  ) =>
    apiRequest<any>(`/worker/bookings/${bookingId}/complete`, {
      method: 'POST',
      body: JSON.stringify(payload),
    }),
  getWorkerEarnings: () => apiRequest<any>('/worker/earnings'),
};
