import { create } from 'zustand';
import { apiRequest, initApiHost, tokenStorage } from '../api/client';
import { UserSummary } from '../api/types';

interface AuthState {
  user: UserSummary | null;
  accessToken: string | null;
  hydrated: boolean;
  hydrate: () => Promise<void>;
  setSession: (access: string, refresh: string, user: UserSummary) => Promise<void>;
  refreshUser: () => Promise<void>;
  logout: () => Promise<void>;
}

export const useAuthStore = create<AuthState>((set, get) => ({
  user: null,
  accessToken: null,
  hydrated: false,

  hydrate: async () => {
    try {
      await initApiHost();
      const { access, userRaw } = await tokenStorage.load();
      if (access && userRaw) {
        set({ accessToken: access, user: JSON.parse(userRaw), hydrated: true });
        return;
      }
    } catch {
      await tokenStorage.clear();
    }
    set({ hydrated: true });
  },

  setSession: async (access, refresh, user) => {
    await tokenStorage.save(access, refresh, JSON.stringify(user));
    set({ accessToken: access, user });
  },

  refreshUser: async () => {
    const me = await apiRequest<{ user: UserSummary }>('/auth/me');
    const { access, refresh } = await tokenStorage.load();
    if (access && refresh) {
      await tokenStorage.save(access, refresh, JSON.stringify(me.user));
    }
    set({ user: me.user });
  },

  logout: async () => {
    try {
      const { refresh } = await tokenStorage.load();
      if (get().accessToken) {
        await apiRequest('/auth/logout', {
          method: 'POST',
          body: JSON.stringify({ refresh_token: refresh }),
        });
      }
    } catch {
      // ignore logout network errors when clearing local state
    } finally {
      await tokenStorage.clear();
      set({ accessToken: null, user: null });
    }
  },
}));
