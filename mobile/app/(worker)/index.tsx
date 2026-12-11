import React, { useState } from 'react';
import { Pressable, RefreshControl, ScrollView, Switch, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import * as Location from 'expo-location';
import { useQuery } from '@tanstack/react-query';
import { MapPin, Radio, ShieldAlert, Star } from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { Button, Card, EmptyState, ErrorBanner, LoadingState, StatusPill } from '../../src/components/UI';
import { useAuthStore } from '../../src/store/authStore';
import { COLORS } from '../../src/theme/tokens';

export default function WorkerDashboardScreen() {
  const router = useRouter();
  const user = useAuthStore((s) => s.user);
  const [toggling, setToggling] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const dashQuery = useQuery({
    queryKey: ['workerDashboard'],
    queryFn: workdoApi.getWorkerDashboard,
    refetchInterval: 10000,
  });

  const handleToggleOnline = async (nextVal: boolean) => {
    setError(null);
    setToggling(true);
    try {
      await workdoApi.setWorkerAvailability(nextVal);
      if (nextVal) {
        const perm = await Location.requestForegroundPermissionsAsync();
        if (perm.status === 'granted') {
          const pos = await Location.getCurrentPositionAsync({ accuracy: Location.Accuracy.Balanced });
          await workdoApi.updateWorkerLocation(pos.coords.latitude, pos.coords.longitude);
        }
      }
      dashQuery.refetch();
    } catch (err: any) {
      setError(err.message);
    } finally {
      setToggling(false);
    }
  };

  if (dashQuery.isLoading || !dashQuery.data) {
    return (
      <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
        <LoadingState label="Loading partner dashboard..." />
      </SafeAreaView>
    );
  }

  const d = dashQuery.data;
  const wp = d.worker_profile;
  const isOnline = Boolean(d.availability?.is_online);

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView
        contentContainerStyle={{ padding: 16, gap: 16, paddingBottom: 32 }}
        refreshControl={
          <RefreshControl
            refreshing={dashQuery.isRefetching}
            onRefresh={() => {
              void dashQuery.refetch();
            }}
            tintColor={COLORS.terracotta}
          />
        }
      >
        <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
          <View>
            <Text style={{ fontSize: 12, color: COLORS.taupe, fontWeight: '600' }}>WORKDO Partner</Text>
            <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>{user?.full_name}</Text>
          </View>
          <StatusPill status={wp?.verification_status || d.verification_status || 'pending'} />
        </View>

        <ErrorBanner message={error} />

        {!d.registered || wp?.verification_status !== 'verified' ? (
          <Card style={{ backgroundColor: COLORS.warningBg, gap: 10 }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
              <ShieldAlert size={18} color={COLORS.warning} />
              <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
                {!d.registered
                  ? 'Complete Partner Onboarding'
                  : `KYC Status: ${wp.verification_status.toUpperCase()}`}
              </Text>
            </View>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              {wp?.rejection_reason ||
                'Upload your Aadhaar/PAN/skill documents and select service categories so Admin can verify your account.'}
            </Text>
            <Button title="Open KYC & Skills Form" onPress={() => router.push('/(worker)/register')} />
          </Card>
        ) : (
          <Card style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
            <View>
              <Text style={{ fontSize: 15, fontWeight: '800', color: COLORS.espresso }}>
                {isOnline ? 'Online · Receiving 5 km Requests' : 'Offline'}
              </Text>
              <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                Status: {d.availability?.status?.toUpperCase()} · {wp.service_area}
              </Text>
            </View>
            <Switch
              value={isOnline}
              disabled={toggling}
              onValueChange={handleToggleOnline}
              trackColor={{ false: COLORS.borderWarm, true: COLORS.success }}
              thumbColor={COLORS.white}
            />
          </Card>
        )}

        {/* Stats Grid */}
        <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 10 }}>
          <Card style={{ width: '48%', gap: 4 }}>
            <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '700' }}>TODAY EARNINGS</Text>
            <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.terracotta }}>
              ₹{d.stats.today_earnings}
            </Text>
          </Card>
          <Card style={{ width: '48%', gap: 4 }}>
            <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '700' }}>COMPLETED JOBS</Text>
            <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>
              {d.stats.completed_jobs}
            </Text>
          </Card>
          <Card style={{ width: '48%', gap: 4 }}>
            <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '700' }}>TODAY / UPCOMING</Text>
            <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>
              {d.stats.today_jobs} / {d.stats.upcoming_jobs}
            </Text>
          </Card>
          <Card style={{ width: '48%', gap: 4 }}>
            <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '700' }}>RATING</Text>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 4 }}>
              <Star size={16} color={COLORS.ochre} fill={COLORS.ochre} />
              <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>
                {wp?.rating_avg ?? '5.0'}
              </Text>
            </View>
          </Card>
        </View>

        <View style={{ flexDirection: 'row', gap: 10 }}>
          <View style={{ flex: 1 }}>
            <Button
              title="Open 5 km Radar"
              onPress={() => router.push('/(worker)/radar')}
              icon={<Radio size={15} color={COLORS.white} />}
            />
          </View>
          <View style={{ flex: 1 }}>
            <Button
              title="Sync GPS"
              variant="outline"
              onPress={async () => {
                try {
                  const perm = await Location.requestForegroundPermissionsAsync();
                  if (perm.status === 'granted') {
                    const pos = await Location.getCurrentPositionAsync({});
                    await workdoApi.updateWorkerLocation(pos.coords.latitude, pos.coords.longitude);
                  } else {
                    await workdoApi.updateWorkerLocation(26.2155, 78.1965);
                  }
                  dashQuery.refetch();
                } catch (e: any) {
                  setError(e.message);
                }
              }}
              icon={<MapPin size={15} color={COLORS.espresso} />}
            />
          </View>
        </View>

        {/* Active Jobs */}
        <View style={{ gap: 10 }}>
          <Text style={{ fontSize: 16, fontWeight: '800', color: COLORS.espresso }}>
            Active Assigned Jobs ({d.active_bookings.length})
          </Text>
          {d.active_bookings.length === 0 ? (
            <EmptyState
              title="No active jobs assigned"
              subtitle="Toggle Online and check the 5 km Radar to accept or counter-bid incoming customer requests."
            />
          ) : (
            d.active_bookings.map((b: any) => (
              <Pressable key={b.id} onPress={() => router.push(`/(worker)/job/${b.id}`)}>
                <Card style={{ gap: 8 }}>
                  <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                    <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.taupe }}>{b.booking_code}</Text>
                    <StatusPill status={b.status} />
                  </View>
                  <Text style={{ fontSize: 15, fontWeight: '800', color: COLORS.espresso }}>{b.service_name}</Text>
                  <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                    Customer: {b.customer_name} · Agreed Labour: ₹{b.agreed_labour_price || b.customer_proposed_labour_price}
                  </Text>
                  <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>
                    Manage Pickup / Navigation / PIN →
                  </Text>
                </Card>
              </Pressable>
            ))
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
