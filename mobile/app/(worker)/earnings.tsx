import React from 'react';
import { RefreshControl, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useQuery } from '@tanstack/react-query';
import { IndianRupee } from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { Card, EmptyState, LoadingState, StatusPill } from '../../src/components/UI';
import { COLORS } from '../../src/theme/tokens';

export default function WorkerEarningsScreen() {
  const earningsQuery = useQuery({
    queryKey: ['workerEarnings'],
    queryFn: workdoApi.getWorkerEarnings,
  });

  if (earningsQuery.isLoading) {
    return (
      <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
        <LoadingState label="Calculating labour earnings..." />
      </SafeAreaView>
    );
  }

  const e = earningsQuery.data;

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView
        contentContainerStyle={{ padding: 16, gap: 14, paddingBottom: 32 }}
        refreshControl={
          <RefreshControl
            refreshing={earningsQuery.isRefetching}
            onRefresh={() => {
              void earningsQuery.refetch();
            }}
            tintColor={COLORS.terracotta}
          />
        }
      >
        <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>Partner Earnings</Text>

        {!e ? (
          <EmptyState
            title="Complete onboarding first"
            subtitle="Once registered and verified, your completed jobs and Cash/UPI earnings appear here."
            icon={<IndianRupee size={24} color={COLORS.taupe} />}
          />
        ) : (
          <>
            <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 10 }}>
              <Card style={{ width: '48%', gap: 4 }}>
                <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '700' }}>TOTAL EARNINGS</Text>
                <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.terracotta }}>
                  ₹{e.total_labour_earnings}
                </Text>
              </Card>
              <Card style={{ width: '48%', gap: 4 }}>
                <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '700' }}>MONTHLY</Text>
                <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>
                  ₹{e.monthly_earnings}
                </Text>
              </Card>
              <Card style={{ width: '48%', gap: 4 }}>
                <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '700' }}>CASH COLLECTED</Text>
                <Text style={{ fontSize: 18, fontWeight: '800', color: COLORS.espresso }}>
                  ₹{e.cash_payments_total}
                </Text>
              </Card>
              <Card style={{ width: '48%', gap: 4 }}>
                <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '700' }}>DIRECT UPI</Text>
                <Text style={{ fontSize: 18, fontWeight: '800', color: COLORS.success }}>
                  ₹{e.upi_payments_total}
                </Text>
              </Card>
            </View>

            <Text style={{ fontSize: 15, fontWeight: '800', color: COLORS.espresso }}>Completed Job Ledger</Text>
            {e.history.length === 0 ? (
              <EmptyState title="No completed jobs yet" subtitle="Completed bookings and payments will be listed here." />
            ) : (
              e.history.map((h: any) => (
                <Card key={h.booking_id} style={{ gap: 6 }}>
                  <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                    <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>{h.booking_code}</Text>
                    <StatusPill status={h.payment_status} />
                  </View>
                  <View style={{ flexDirection: 'row', justifyContent: 'space-between' }}>
                    <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                      Method: {h.payment_method.toUpperCase()}
                    </Text>
                    <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>₹{h.amount}</Text>
                  </View>
                </Card>
              ))
            )}
          </>
        )}
      </ScrollView>
    </SafeAreaView>
  );
}
