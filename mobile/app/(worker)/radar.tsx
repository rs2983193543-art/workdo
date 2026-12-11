import React, { useState } from 'react';
import { RefreshControl, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { Check, Navigation, Radio, X } from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { Button, Card, EmptyState, ErrorBanner, Input, LoadingState } from '../../src/components/UI';
import { COLORS } from '../../src/theme/tokens';

export default function WorkerRadarScreen() {
  const router = useRouter();
  const queryClient = useQueryClient();
  const [bidPrices, setBidPrices] = useState<Record<string, string>>({});
  const [bidMsgs, setBidMsgs] = useState<Record<string, string>>({});
  const [busyId, setBusyId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const radarQuery = useQuery({
    queryKey: ['workerRadar'],
    queryFn: workdoApi.getWorkerRadar,
    refetchInterval: 6000,
  });

  const handleAccept = async (bookingId: string) => {
    setError(null);
    setBusyId(bookingId);
    try {
      await workdoApi.acceptRadarBooking(bookingId);
      queryClient.invalidateQueries({ queryKey: ['workerDashboard'] });
      queryClient.invalidateQueries({ queryKey: ['workerRadar'] });
      router.push(`/(worker)/job/${bookingId}`);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setBusyId(null);
    }
  };

  const handleCounter = async (bookingId: string) => {
    const price = Number(bidPrices[bookingId]);
    if (!price || price <= 0) {
      setError('Enter a valid counter-bid amount.');
      return;
    }
    setError(null);
    setBusyId(bookingId);
    try {
      await workdoApi.counterOfferBooking(bookingId, price, bidMsgs[bookingId] || undefined);
      setNotice(`Counter-bid ₹${price} sent to customer.`);
      radarQuery.refetch();
    } catch (err: any) {
      setError(err.message);
    } finally {
      setBusyId(null);
    }
  };

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView
        contentContainerStyle={{ padding: 16, gap: 14, paddingBottom: 32 }}
        refreshControl={
          <RefreshControl
            refreshing={radarQuery.isRefetching}
            onRefresh={() => {
              void radarQuery.refetch();
            }}
            tintColor={COLORS.terracotta}
          />
        }
      >
        <View>
          <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>5 km Nearby Request Radar</Text>
          <Text style={{ fontSize: 12, color: COLORS.taupe }}>
            Accept at customer offer or send a counter-bid in real time
          </Text>
        </View>

        {notice ? (
          <Card style={{ backgroundColor: COLORS.successBg, borderColor: '#C5DBC9' }}>
            <Text style={{ fontSize: 12, color: COLORS.success, fontWeight: '700' }}>{notice}</Text>
          </Card>
        ) : null}
        <ErrorBanner message={error} />

        {radarQuery.isLoading ? (
          <LoadingState label="Scanning 5 km zone..." />
        ) : (radarQuery.data || []).length === 0 ? (
          <EmptyState
            title="No open requests within 5 km"
            subtitle="Make sure your status is Online on Dashboard and skills match customer categories."
            icon={<Radio size={26} color={COLORS.taupe} />}
          />
        ) : (
          (radarQuery.data || []).map((req) => (
            <Card key={req.id} style={{ gap: 10 }}>
              <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                <Text style={{ fontSize: 15, fontWeight: '800', color: COLORS.espresso }}>{req.service_name}</Text>
                <View style={{ flexDirection: 'row', alignItems: 'center', gap: 4 }}>
                  <Navigation size={13} color={COLORS.terracotta} />
                  <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>
                    {req.distance_km} km · {req.eta_minutes}m
                  </Text>
                </View>
              </View>

              <Text style={{ fontSize: 12, color: COLORS.taupe }}>{req.problem_description}</Text>

              <View style={{ flexDirection: 'row', justifyContent: 'space-between', backgroundColor: COLORS.sand, padding: 10, borderRadius: 8 }}>
                <Text style={{ fontSize: 12, fontWeight: '600', color: COLORS.espresso }}>
                  Customer Offer: ₹{req.customer_proposed_labour_price}
                </Text>
                {req.material_total_amount > 0 ? (
                  <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>
                    + Hardware Pickup (₹{req.material_total_amount})
                  </Text>
                ) : null}
              </View>

              <View style={{ flexDirection: 'row', gap: 8 }}>
                <View style={{ flex: 1 }}>
                  <Button
                    title={`Accept ₹${req.customer_proposed_labour_price}`}
                    loading={busyId === req.id}
                    onPress={() => handleAccept(req.id)}
                    icon={<Check size={15} color={COLORS.white} />}
                  />
                </View>
                <Button
                  title="Decline"
                  variant="outline"
                  onPress={async () => {
                    await workdoApi.rejectRadarBooking(req.id);
                    radarQuery.refetch();
                  }}
                  icon={<X size={15} color={COLORS.espresso} />}
                />
              </View>

              <View style={{ borderTopWidth: 1, borderTopColor: COLORS.borderWarm, paddingTop: 10, gap: 8 }}>
                <Input
                  placeholder="Counter-bid labour price (INR)"
                  keyboardType="numeric"
                  value={bidPrices[req.id] || ''}
                  onChangeText={(v) => setBidPrices((prev) => ({ ...prev, [req.id]: v }))}
                />
                <Input
                  placeholder="Note to customer (optional)"
                  value={bidMsgs[req.id] || ''}
                  onChangeText={(v) => setBidMsgs((prev) => ({ ...prev, [req.id]: v }))}
                />
                <Button
                  title="Send Counter-Bid"
                  variant="secondary"
                  loading={busyId === req.id}
                  onPress={() => handleCounter(req.id)}
                />
              </View>
            </Card>
          ))
        )}
      </ScrollView>
    </SafeAreaView>
  );
}
