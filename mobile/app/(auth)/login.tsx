import React, { useEffect, useState } from 'react';
import { ScrollView, Text, TouchableOpacity, View } from 'react-native';
import { useRouter } from 'expo-router';
import { SafeAreaView } from 'react-native-safe-area-context';
import {
  Briefcase,
  CheckCircle2,
  Package,
  PhoneCall,
  Radio,
  Server,
  ShieldCheck,
  User,
  Wrench,
  Zap,
} from 'lucide-react-native';
import { checkBackendHealth, getApiHostUrl, setCustomApiHost } from '../../src/api/client';
import { workdoApi } from '../../src/api/services';
import { Button, Card, ErrorBanner, Input } from '../../src/components/UI';
import { useAuthStore } from '../../src/store/authStore';
import { COLORS } from '../../src/theme/tokens';

const QUICK_ACCOUNTS: {
  label: string;
  subtitle: string;
  phone: string;
  role: 'customer' | 'worker';
}[] = [
  { label: 'Aarav Verma', subtitle: 'Customer Account · Book, Bid & Track', phone: '+919900112233', role: 'customer' },
  { label: 'Rameshwar Sharma', subtitle: 'Verified Plumber · 5 km Radar & Pickup', phone: '+919826299887', role: 'worker' },
  { label: 'Manoj Kushwah', subtitle: 'Verified Electrician · AC & Electrical', phone: '+919826288776', role: 'worker' },
  { label: 'Sunita Devi', subtitle: 'Verified Daily Help · Maid & Cook', phone: '+919826277665', role: 'worker' },
];

export default function LoginScreen() {
  const router = useRouter();
  const setSession = useAuthStore((s) => s.setSession);

  const [role, setRole] = useState<'customer' | 'worker'>('customer');
  const [phone, setPhone] = useState('+919900112233');
  const [fullName, setFullName] = useState('');
  const [otp, setOtp] = useState('');
  const [otpSent, setOtpSent] = useState(false);
  const [devHint, setDevHint] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [serverUrl, setServerUrl] = useState(getApiHostUrl());
  const [serverOnline, setServerOnline] = useState<boolean | null>(null);
  const [editingServer, setEditingServer] = useState(false);

  const probeServer = async () => {
    const res = await checkBackendHealth();
    setServerUrl(res.url);
    setServerOnline(res.ok);
  };

  useEffect(() => {
    probeServer();
  }, []);

  const handleRequestOtp = async () => {
    setError(null);
    setLoading(true);
    try {
      const res = await workdoApi.requestOtp(
        phone.trim(),
        role === 'worker' ? 'worker_register' : 'login',
        role
      );
      setOtpSent(true);
      setDevHint(res.dev_otp_hint || null);
      if (res.dev_otp_hint) {
        setOtp(res.dev_otp_hint);
      }
    } catch (err: any) {
      setError(err?.message || `Backend unreachable at ${getApiHostUrl()}`);
    } finally {
      setLoading(false);
    }
  };

  const handleVerifyOtp = async () => {
    setError(null);
    setLoading(true);
    try {
      const res = await workdoApi.verifyOtp(
        phone.trim(),
        otp.trim(),
        role,
        fullName.trim() || undefined
      );
      await setSession(res.access_token, res.refresh_token, res.user);
      if (res.user.role === 'worker') {
        router.replace('/(worker)');
      } else {
        router.replace('/(customer)');
      }
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  const handleQuickDemoLogin = async (acc: (typeof QUICK_ACCOUNTS)[number]) => {
    setError(null);
    setLoading(true);
    setRole(acc.role);
    setPhone(acc.phone);
    try {
      const req = await workdoApi.requestOtp(
        acc.phone,
        acc.role === 'worker' ? 'worker_register' : 'login',
        acc.role
      );
      const code = req.dev_otp_hint || '123456';
      const ver = await workdoApi.verifyOtp(acc.phone, code, acc.role);
      await setSession(ver.access_token, ver.refresh_token, ver.user);
      if (ver.user.role === 'worker') {
        router.replace('/(worker)');
      } else {
        router.replace('/(customer)');
      }
    } catch (err: any) {
      setError(err?.message || `Cannot reach backend at ${getApiHostUrl()}`);
    } finally {
      setLoading(false);
    }
  };

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView contentContainerStyle={{ padding: 20, gap: 16, paddingBottom: 36 }}>
        {/* Brand Header */}
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12, marginTop: 4 }}>
          <View
            style={{
              width: 44,
              height: 44,
              borderRadius: 12,
              backgroundColor: COLORS.terracotta,
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <Wrench size={22} color={COLORS.white} />
          </View>
          <View style={{ flex: 1 }}>
            <Text style={{ fontSize: 24, fontWeight: '800', color: COLORS.espresso, letterSpacing: -0.4 }}>
              WORKDO
            </Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe, fontWeight: '600' }}>
              Instant · Daily · Pro Home Services &amp; Hardware Hub
            </Text>
          </View>
        </View>

        {/* Platform Capabilities Strip */}
        <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 8 }}>
          {[
            { icon: Zap, text: '15s Voice & Photos' },
            { icon: Radio, text: '5 km Live Radar' },
            { icon: Package, text: 'Hardware Pickup' },
            { icon: ShieldCheck, text: '4-Digit Job PIN' },
          ].map((pill) => {
            const Icon = pill.icon;
            return (
              <View
                key={pill.text}
                style={{
                  flexDirection: 'row',
                  alignItems: 'center',
                  gap: 5,
                  backgroundColor: COLORS.white,
                  borderColor: COLORS.borderWarm,
                  borderWidth: 1,
                  borderRadius: 8,
                  paddingHorizontal: 9,
                  paddingVertical: 5,
                }}
              >
                <Icon size={12} color={COLORS.terracotta} />
                <Text style={{ fontSize: 11, fontWeight: '600', color: COLORS.espresso }}>{pill.text}</Text>
              </View>
            );
          })}
        </View>

        {/* Role Selector */}
        <View style={{ flexDirection: 'row', gap: 10 }}>
          <TouchableOpacity
            activeOpacity={0.8}
            onPress={() => {
              setRole('customer');
              setPhone('+919900112233');
            }}
            style={{
              flex: 1,
              padding: 12,
              borderRadius: 10,
              borderWidth: 1,
              borderColor: role === 'customer' ? COLORS.terracotta : COLORS.borderWarm,
              backgroundColor: role === 'customer' ? COLORS.instantBg : COLORS.white,
              flexDirection: 'row',
              alignItems: 'center',
              justifyContent: 'center',
              gap: 8,
            }}
          >
            <User size={16} color={role === 'customer' ? COLORS.terracotta : COLORS.taupe} />
            <Text style={{ fontSize: 13, fontWeight: '700', color: role === 'customer' ? COLORS.terracotta : COLORS.espresso }}>
              Customer App
            </Text>
          </TouchableOpacity>

          <TouchableOpacity
            activeOpacity={0.8}
            onPress={() => {
              setRole('worker');
              setPhone('+919826299887');
            }}
            style={{
              flex: 1,
              padding: 12,
              borderRadius: 10,
              borderWidth: 1,
              borderColor: role === 'worker' ? COLORS.terracotta : COLORS.borderWarm,
              backgroundColor: role === 'worker' ? COLORS.instantBg : COLORS.white,
              flexDirection: 'row',
              alignItems: 'center',
              justifyContent: 'center',
              gap: 8,
            }}
          >
            <Briefcase size={16} color={role === 'worker' ? COLORS.terracotta : COLORS.taupe} />
            <Text style={{ fontSize: 13, fontWeight: '700', color: role === 'worker' ? COLORS.terracotta : COLORS.espresso }}>
              Partner App
            </Text>
          </TouchableOpacity>
        </View>

        {/* OTP Login Card */}
        <Card style={{ gap: 14 }}>
          <ErrorBanner message={error} />

          <Input
            label="Mobile Number"
            value={phone}
            onChangeText={setPhone}
            keyboardType="phone-pad"
            placeholder="+91 99001 12233"
          />

          {!otpSent ? (
            <Button
              title="Send Verification OTP"
              onPress={handleRequestOtp}
              loading={loading}
              icon={<PhoneCall size={16} color={COLORS.white} />}
            />
          ) : (
            <>
              <Input
                label="Your Full Name (for new accounts)"
                value={fullName}
                onChangeText={setFullName}
                placeholder={role === 'worker' ? 'e.g. Rajesh Kumar' : 'e.g. Aarav Verma'}
              />
              <Input
                label="6-Digit OTP"
                value={otp}
                onChangeText={setOtp}
                keyboardType="number-pad"
                maxLength={6}
                placeholder="Enter 6-digit code"
              />
              {devHint ? (
                <Text style={{ fontSize: 11, color: COLORS.success, fontWeight: '600' }}>
                  Development OTP code: {devHint}
                </Text>
              ) : null}

              <Button
                title="Verify & Enter App"
                onPress={handleVerifyOtp}
                loading={loading}
                icon={<ShieldCheck size={16} color={COLORS.white} />}
              />
              <Button
                title="Change Phone Number"
                variant="outline"
                onPress={() => {
                  setOtpSent(false);
                  setOtp('');
                }}
              />
            </>
          )}
        </Card>

        {/* 1-Tap Quick Demo Access */}
        <Card style={{ backgroundColor: COLORS.sand, gap: 10 }}>
          <View>
            <Text style={{ fontSize: 13, fontWeight: '800', color: COLORS.espresso }}>
              1-Tap Quick Sign In (Explore Full App)
            </Text>
            <Text style={{ fontSize: 11, color: COLORS.taupe }}>
              Tap any profile below to enter Customer or Partner dashboard directly:
            </Text>
          </View>

          {QUICK_ACCOUNTS.map((acc) => (
            <TouchableOpacity
              key={acc.phone}
              activeOpacity={0.8}
              disabled={loading}
              onPress={() => handleQuickDemoLogin(acc)}
              style={{
                backgroundColor: COLORS.white,
                borderColor: COLORS.borderWarm,
                borderWidth: 1,
                borderRadius: 10,
                padding: 11,
                flexDirection: 'row',
                justifyContent: 'space-between',
                alignItems: 'center',
              }}
            >
              <View style={{ flex: 1, paddingRight: 8 }}>
                <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>
                  {acc.label} ({acc.role === 'customer' ? 'Customer' : 'Worker'})
                </Text>
                <Text style={{ fontSize: 11, color: COLORS.taupe }}>{acc.subtitle}</Text>
              </View>
              <View
                style={{
                  backgroundColor: COLORS.instantBg,
                  paddingHorizontal: 10,
                  paddingVertical: 6,
                  borderRadius: 8,
                }}
              >
                <Text style={{ fontSize: 11, fontWeight: '700', color: COLORS.terracotta }}>Open →</Text>
              </View>
            </TouchableOpacity>
          ))}
        </Card>

        {/* Live Backend Connection Diagnostics */}
        <Card style={{ gap: 10 }}>
          <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6, flex: 1 }}>
              {serverOnline ? (
                <CheckCircle2 size={15} color={COLORS.success} />
              ) : (
                <Server size={15} color={serverOnline === false ? COLORS.error : COLORS.taupe} />
              )}
              <Text numberOfLines={1} style={{ fontSize: 12, fontWeight: '700', color: COLORS.espresso, flex: 1 }}>
                {serverOnline === true
                  ? `API Connected: ${serverUrl}`
                  : serverOnline === false
                  ? `API Offline: ${serverUrl}`
                  : `Checking ${serverUrl}...`}
              </Text>
            </View>
            <TouchableOpacity onPress={() => setEditingServer((v) => !v)}>
              <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>
                {editingServer ? 'Close' : 'Change IP'}
              </Text>
            </TouchableOpacity>
          </View>

          {editingServer ? (
            <View style={{ gap: 8 }}>
              <Input
                label="Backend Base URL (Your Laptop Wi-Fi IP:8000)"
                value={serverUrl}
                onChangeText={setServerUrl}
                autoCapitalize="none"
                placeholder="http://192.168.1.42:8000"
              />
              <Button
                title="Save & Test Connection"
                variant="secondary"
                onPress={async () => {
                  await setCustomApiHost(serverUrl);
                  await probeServer();
                  setEditingServer(false);
                }}
              />
            </View>
          ) : null}
        </Card>
      </ScrollView>
    </SafeAreaView>
  );
}
