const API_BASE = import.meta.env.VITE_API_URL || 'http://localhost:8000/api/v1';

const ACCESS_KEY = 'workdo_admin_access';
const REFRESH_KEY = 'workdo_admin_refresh';
const USER_KEY = 'workdo_admin_user';

export interface AdminSessionUser {
  id: string;
  phone: string;
  email: string | null;
  full_name: string;
  role: string;
  permissions?: string[];
  admin_role?: string;
}

export function getStoredSession(): { token: string | null; user: AdminSessionUser | null } {
  const token = localStorage.getItem(ACCESS_KEY);
  const rawUser = localStorage.getItem(USER_KEY);
  try {
    return { token, user: rawUser ? JSON.parse(rawUser) : null };
  } catch {
    return { token: null, user: null };
  }
}

export function saveSession(access: string, refresh: string, user: AdminSessionUser) {
  localStorage.setItem(ACCESS_KEY, access);
  localStorage.setItem(REFRESH_KEY, refresh);
  localStorage.setItem(USER_KEY, JSON.stringify(user));
}

export function clearSession() {
  localStorage.removeItem(ACCESS_KEY);
  localStorage.removeItem(REFRESH_KEY);
  localStorage.removeItem(USER_KEY);
}

async function request<T>(path: string, options: RequestInit = {}): Promise<T> {
  const token = localStorage.getItem(ACCESS_KEY);
  const headers: Record<string, string> = {
    ...(options.headers as Record<string, string> | undefined),
  };
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }
  if (options.body && !(options.body instanceof FormData) && !headers['Content-Type']) {
    headers['Content-Type'] = 'application/json';
  }

  let res = await fetch(`${API_BASE}${path}`, { ...options, headers });

  if (res.status === 401 && localStorage.getItem(REFRESH_KEY)) {
    const refRes = await fetch(`${API_BASE}/auth/refresh`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ refresh_token: localStorage.getItem(REFRESH_KEY) }),
    });
    if (refRes.ok) {
      const refData = await refRes.json();
      saveSession(refData.access_token, refData.refresh_token, {
        ...refData.user,
        admin_role: refData.profile?.admin_profile?.admin_role,
        permissions: refData.profile?.admin_profile?.permissions || [],
      });
      headers.Authorization = `Bearer ${refData.access_token}`;
      res = await fetch(`${API_BASE}${path}`, { ...options, headers });
    } else {
      clearSession();
    }
  }

  if (!res.ok) {
    const errBody = await res.json().catch(() => ({}));
    throw new Error(errBody.detail || `Request failed (${res.status})`);
  }
  return res.json();
}

export const adminApi = {
  login: async (email: string, password: string) => {
    const res = await request<any>('/auth/admin/login', {
      method: 'POST',
      body: JSON.stringify({ email, password }),
    });
    const sessionUser: AdminSessionUser = {
      ...res.user,
      admin_role: res.profile?.admin_profile?.admin_role,
      permissions: res.profile?.admin_profile?.permissions || [],
    };
    saveSession(res.access_token, res.refresh_token, sessionUser);
    return sessionUser;
  },
  logout: async () => {
    const rt = localStorage.getItem(REFRESH_KEY);
    try {
      await request('/auth/logout', { method: 'POST', body: JSON.stringify({ refresh_token: rt }) });
    } finally {
      clearSession();
    }
  },
  getAnalytics: () => request<any>('/admin/analytics'),
  getUsers: (role?: string) => request<any[]>(`/admin/users${role ? `?role=${encodeURIComponent(role)}` : ''}`),
  patchUserStatus: (userId: string, is_active: boolean) =>
    request(`/admin/users/${userId}/status`, { method: 'PATCH', body: JSON.stringify({ is_active }) }),
  getWorkerVerifications: (status?: string) =>
    request<any[]>(`/admin/workers/verifications${status ? `?status_filter=${encodeURIComponent(status)}` : ''}`),
  verifyWorker: (workerProfileId: string, decision: string, rejection_reason?: string) =>
    request(`/admin/workers/${workerProfileId}/verify`, {
      method: 'POST',
      body: JSON.stringify({ decision, rejection_reason }),
    }),
  getCatalog: () => request<{ categories: any[]; services: any[] }>('/admin/categories'),
  createCategory: (payload: any) =>
    request('/admin/categories', { method: 'POST', body: JSON.stringify(payload) }),
  createService: (payload: any) =>
    request('/admin/services', { method: 'POST', body: JSON.stringify(payload) }),
  patchService: (serviceId: string, payload: any) =>
    request(`/admin/services/${serviceId}`, { method: 'PATCH', body: JSON.stringify(payload) }),
  getHardwareProducts: () => request<any[]>('/admin/hardware/products'),
  createHardwareProduct: (payload: any) =>
    request('/admin/hardware/products', { method: 'POST', body: JSON.stringify(payload) }),
  updateProductStock: (productId: string, payload: any) =>
    request(`/admin/hardware/products/${productId}/stock`, { method: 'PATCH', body: JSON.stringify(payload) }),
  getHardwareOrders: () => request<any[]>('/admin/hardware/orders'),
  getPickups: () => request<any[]>('/admin/hardware/pickups'),
  verifyPickupToken: (tokenCode: string) =>
    request<any>(`/hardware/pickups/${encodeURIComponent(tokenCode)}/verify`, { method: 'POST' }),
  getBookings: (statusFilter?: string) =>
    request<any[]>(`/admin/bookings${statusFilter ? `?status_filter=${encodeURIComponent(statusFilter)}` : ''}`),
  assignWorkerToBooking: (bookingId: string, worker_user_id: string) =>
    request(`/admin/bookings/${bookingId}/assign`, { method: 'POST', body: JSON.stringify({ worker_user_id }) }),
  triggerMatchingRetry: () => request<any>('/admin/bookings/retry-matching', { method: 'POST' }),
  getPayments: () => request<any[]>('/admin/payments'),
  getSettings: () => request<any[]>('/admin/settings'),
  updateSettings: (updates: Record<string, any>) =>
    request('/admin/settings', { method: 'PATCH', body: JSON.stringify({ updates }) }),
  getComplaints: () => request<any[]>('/admin/complaints'),
  patchComplaint: (id: string, status: string, resolution_notes?: string) =>
    request(`/admin/complaints/${id}`, { method: 'PATCH', body: JSON.stringify({ status, resolution_notes }) }),
  getAuditLogs: () => request<any[]>('/admin/audit-logs?limit=100'),
};
