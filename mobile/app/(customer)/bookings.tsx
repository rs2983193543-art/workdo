import React, { useState } from 'react';
import { Pressable, RefreshControl, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { useQuery } from '@tanstack/react-query';
import { ClipboardList } from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { Card, EmptyState, LoadingState, StatusPill } from '../../src/components/UI';
import { COLORS } from '../../src/theme/tokens';

export default function CustomerBookingsScreen() {
  const router = useRouter();
  const [filter, setFilter] = useState<'active' | 'completed' | 'cancelled'>('active');

  const bookingsQuery = useQuery({
    queryKey: ['bookings'],
    queryFn: () => workdoApi.getBookings(),
  });

  const rows = (bookingsQuery.data || []).filter((b) => {
    if (filter === 'completed') return b.status === 'job_completed';
    if (filter === 'cancelled') return ['cancelled', 'expired'].includes(b.status);
    return !['job_completed', 'cancelled', 'expired'].includes(b.status);
  });

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView
        contentContainerStyle={{ padding: 16, gap: 14, paddingBottom: 32 }}
        refreshControl={
          <RefreshControl
            refreshing={bookingsQuery.isRefetching}
            onRefresh={() => {
              void bookingsQuery.refetch();
            }}
            tintColor={COLORS.terracotta}
          />
        }
      >
        <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>My Bookings</Text>

        <View style={{ flexDirection: 'row', gap: 8 }}>
          {(['active', 'completed', 'cancelled'] as const).map((tab) => {
            const active = filter === tab;
            return (
              <Pressable
                key={tab}
                onPress={() => setFilter(tab)}
                style={{
                  paddingHorizontal: 14,
                  paddingVertical: 8,
                  borderRadius: 8,
                  backgroundColor: active ? COLORS.terracotta : COLORS.white,
                  borderWidth: 1,
                  borderColor: active ? COLORS.terracotta : COLORS.borderWarm,
                }}
              >
                <Text style={{ fontSize: 12, fontWeight: '700', color: active ? COLORS.white : COLORS.espresso, textTransform: 'capitalize' }}>
                  {tab}
                </Text>
              </Pressable>
            );
          })}
        </View>

        {bookingsQuery.isLoading ? (
          <LoadingState label="Loading your bookings..." />
        ) : rows.length === 0 ? (
          <EmptyState
            title={`No ${filter} bookings`}
            subtitle="Requests you create or complete appear here with live status and payment records."
            icon={<ClipboardList size={24} color={COLORS.taupe} />}
          />
        ) : (
          rows.map((b) => (
            <Pressable key={b.id} onPress={() => router.push(`/(customer)/booking/${b.id}`)}>
              <Card style={{ gap: 8 }}>
                <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                  <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.taupe }}>{b.booking_code}</Text>
                  <StatusPill status={b.status} />
                </View>
                <Text style={{ fontSize: 15, fontWeight: '800', color: COLORS.espresso }}>{b.service_name}</Text>
                <Text numberOfLines={2} style={{ fontSize: 12, color: COLORS.taupe }}>{b.problem_description}</Text>
                <View style={{ flexDirection: 'row', justifyContent: 'space-between', marginTop: 4 }}>
                  <Text style={{ fontSize: 12, color: COLORS.espresso, fontWeight: '700' }}>
                    Total ₹{b.total_payable_amount}
                  </Text>
                  <Text style={{ fontSize: 12, color: COLORS.terracotta, fontWeight: '700' }}>
                    Open Details →
                  </Text>
                </View>
              </Card>
            </Pressable>
          ))
        )}
      </ScrollView>
    </SafeAreaView>
  );
}
