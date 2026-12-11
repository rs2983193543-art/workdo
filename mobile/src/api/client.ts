import { Platform } from 'react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import Constants from 'expo-constants';
import * as SecureStore from 'expo-secure-store';

function detectDefaultHost(): string {
  try {
    const expoConfigHost =
      typeof Constants?.expoConfig?.hostUri === 'string' ? Constants.expoConfig.hostUri : '';
    const debuggerHost =
      typeof Constants?.expoGoConfig?.debuggerHost === 'string'
        ? Constants.expoGoConfig.debuggerHost
        : '';
    const hostUri = expoConfigHost || debuggerHost;
    const host = hostUri.split(':')[0]?.trim() || '';
    if (host && !host.includes('exp.direct') && !host.includes('expo.dev')) {
      return `http://${host}:8000`;
    }
  } catch {
    // fallback safely below
  }
  return Platform.OS === 'android' ? 'http://10.0.2.2:8000' : 'http://localhost:8000';
}

const DEFAULT_BASE = process.env.EXPO_PUBLIC_API_URL
  ? process.env.EXPO_PUBLIC_API_URL.replace(/\/api\/v1$/, '')
  : detectDefaultHost();

let activeHostUrl = DEFAULT_BASE;

const CUSTOM_SERVER_KEY = 'workdo_custom_server_url';
const ACCESS_KEY = 'workdo_access_token';
const REFRESH_KEY = 'workdo_refresh_token';
const USER_KEY = 'workdo_user_summary';

export function getApiHostUrl(): string {
  return activeHostUrl;
}

export function getApiUrl(): string {
  return `${activeHostUrl}/api/v1`;
}

export function getWsUrl(): string {
  if (process.env.EXPO_PUBLIC_WS_URL && activeHostUrl === DEFAULT_BASE) {
    return process.env.EXPO_PUBLIC_WS_URL;
  }
  return `${activeHostUrl.replace(/^http/, 'ws')}/ws`;
}

export function getMediaBaseUrl(): string {
  return activeHostUrl;
}

function applyHostUrl(raw: string): void {
  const clean = raw.trim().replace(/\/+$/, '').replace(/\/api\/v1$/, '');
  if (!clean) return;
  activeHostUrl = clean;
}

export async function initApiHost(): Promise<string> {
  if (process.env.EXPO_PUBLIC_API_URL) {
    return activeHostUrl;
  }
  try {
    const saved = await AsyncStorage.getItem(CUSTOM_SERVER_KEY);
    if (saved) {
      applyHostUrl(saved);
    }
  } catch {
    // ignore storage read error
  }
  return activeHostUrl;
}

export async function setCustomApiHost(rawUrl: string): Promise<string> {
  const normalized = rawUrl.trim().startsWith('http') ? rawUrl.trim() : `http://${rawUrl.trim()}`;
  applyHostUrl(normalized);
  try {
    await AsyncStorage.setItem(CUSTOM_SERVER_KEY, activeHostUrl);
  } catch {
    // ignore storage write error
  }
  return activeHostUrl;
}

export async function checkBackendHealth(): Promise<{ ok: boolean; url: string; detail?: string }> {
  try {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 3500);
    const res = await fetch(`${activeHostUrl}/health`, { signal: controller.signal });
    clearTimeout(timer);
    return { ok: res.ok, url: activeHostUrl };
  } catch (err: any) {
    return { ok: false, url: activeHostUrl, detail: err?.message || 'Unreachable' };
  }
}

async function setSecureItem(key: string, val: string): Promise<void> {
  if (Platform.OS === 'web') {
    await AsyncStorage.setItem(key, val);
    return;
  }
  await SecureStore.setItemAsync(key, val);
}

async function getSecureItem(key: string): Promise<string | null> {
  if (Platform.OS === 'web') {
    return AsyncStorage.getItem(key);
  }
  return SecureStore.getItemAsync(key);
}

async function removeSecureItem(key: string): Promise<void> {
  if (Platform.OS === 'web') {
    await AsyncStorage.removeItem(key);
    return;
  }
  await SecureStore.deleteItemAsync(key);
}

export const tokenStorage = {
  save: async (access: string, refresh: string, userJson: string) => {
    await Promise.all([
      setSecureItem(ACCESS_KEY, access),
      setSecureItem(REFRESH_KEY, refresh),
      AsyncStorage.setItem(USER_KEY, userJson),
    ]);
  },
  load: async () => {
    const [access, refresh, userRaw] = await Promise.all([
      getSecureItem(ACCESS_KEY),
      getSecureItem(REFRESH_KEY),
      AsyncStorage.getItem(USER_KEY),
    ]);
    return { access, refresh, userRaw };
  },
  clear: async () => {
    await Promise.all([
      removeSecureItem(ACCESS_KEY),
      removeSecureItem(REFRESH_KEY),
      AsyncStorage.removeItem(USER_KEY),
    ]);
  },
};

export async function apiRequest<T>(path: string, options: RequestInit = {}): Promise<T> {
  const access = await getSecureItem(ACCESS_KEY);
  const isMultipart = options.body instanceof FormData;
  const headers: Record<string, string> = {
    ...(options.headers as Record<string, string> | undefined),
  };
  if (access) {
    headers.Authorization = `Bearer ${access}`;
  }
  if (options.body && !isMultipart && !headers['Content-Type']) {
    headers['Content-Type'] = 'application/json';
  }

  const doFetch = async (reqHeaders: Record<string, string>) => {
    const controller = new AbortController();
    const timeoutMs = isMultipart ? 30000 : 10000;
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    try {
      return await fetch(`${getApiUrl()}${path}`, {
        ...options,
        headers: reqHeaders,
        signal: controller.signal,
      });
    } catch (err: any) {
      if (err?.name === 'AbortError') {
        throw new Error(
          `Request timed out (${getApiHostUrl()}). Verify Backend is running on --host 0.0.0.0 --port 8000 and Windows Firewall allows port 8000.`
        );
      }
      if (err?.message === 'Network request failed') {
        throw new Error(
          `Cannot reach backend at ${getApiHostUrl()}. Check same Wi-Fi/hotspot or tap "Change IP" at bottom.`
        );
      }
      throw err;
    } finally {
      clearTimeout(timer);
    }
  };

  let res = await doFetch(headers);
  if (res.status === 401) {
    const refresh = await getSecureItem(REFRESH_KEY);
    if (refresh) {
      try {
        const refRes = await fetch(`${getApiUrl()}/auth/refresh`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ refresh_token: refresh }),
        });
        if (refRes.ok) {
          const refData = await refRes.json();
          await tokenStorage.save(refData.access_token, refData.refresh_token, JSON.stringify(refData.user));
          headers.Authorization = `Bearer ${refData.access_token}`;
          res = await doFetch(headers);
        } else {
          await tokenStorage.clear();
        }
      } catch {
        await tokenStorage.clear();
      }
    }
  }

  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || `API request failed (${res.status})`);
  }
  return res.json();
}
