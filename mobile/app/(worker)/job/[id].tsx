import React, { useState } from 'react';
import { Linking, Pressable, RefreshControl, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useLocalSearchParams, useRouter } from 'expo-router';
import * as ImagePicker from 'expo-image-picker';
import * as Location from 'expo-location';
import { useQuery } from '@tanstack/react-query';
import { ArrowLeft, Camera, CheckCircle, KeyRound, Navigation, Package, Phone, QrCode } from 'lucide-react-native';
import { workdoApi } from '../../../src/api/services';
import { MapLocationPicker } from '../../../src/components/MapLocationPicker';
import { Button, Card, ErrorBanner, Input, LoadingState, StatusPill } from '../../../src/components/UI';
import { COLORS } from '../../../src/theme/tokens';

export default function WorkerJobDetailScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const bookingId = String(id);

  const [pin, setPin] = useState('');
  const [completionNotes, setCompletionNotes] = useState('');
  const [paymentMethod, setPaymentMethod] = useState<'cash' | 'upi_direct'>('cash');
  const [selectedProdId, setSelectedProdId] = useState('');
  const [extraQty, setExtraQty] = useState('1');
  const [extraReason, setExtraReason] = useState('');
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const bookingQuery = useQuery({
    queryKey: ['booking', bookingId],
    queryFn: () => workdoApi.getBooking(bookingId),
    enabled: Boolean(bookingId),
    refetchInterval: 7000,
  });

  const pickupsQuery = useQuery({
    queryKey: ['pickups', bookingId],
    queryFn: () => workdoApi.getBookingPickups(bookingId),
    enabled: Boolean(bookingId),
  });

  const productsQuery = useQuery({
    queryKey: ['hardwareProductsAll'],
    queryFn: () => workdoApi.getHardwareProducts({ in_stock_only: true }),
  });

  const refreshAll = () => {
    bookingQuery.refetch();
    pickupsQuery.refetch();
  };

  if (bookingQuery.isLoading || !bookingQuery.data) {
    return (
      <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
        <LoadingState label="Loading job execution details..." />
      </SafeAreaView>
    );
  }

  const b = bookingQuery.data;

  const shareLiveGps = async () => {
    setError(null);
    try {
      const perm = await Location.requestForegroundPermissionsAsync();
      if (perm.status === 'granted') {
        const pos = await Location.getCurrentPositionAsync({});
        await workdoApi.updateWorkerLocation(pos.coords.latitude, pos.coords.longitude);
        setNotice('Live GPS location shared with customer.');
      } else {
        await workdoApi.updateWorkerLocation(b.service_lat - 0.002, b.service_lng - 0.002);
        setNotice('Simulated nearby coordinate updated.');
      }
      refreshAll();
    } catch (err: any) {
      setError(err.message);
    }
  };

  const uploadCompletionPhoto = async () => {
    const res = await ImagePicker.launchImageLibraryAsync({
      mediaTypes: ['images'],
      quality: 0.75,
    });
    if (!res.canceled && res.assets[0]?.uri) {
      await workdoApi.uploadBookingPhoto(b.id, res.assets[0].uri, 'completion_photo');
      setNotice('Completion photo uploaded.');
      refreshAll();
    }
  };

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView
        contentContainerStyle={{ padding: 16, gap: 14, paddingBottom: 40 }}
        refreshControl={
          <RefreshControl refreshing={bookingQuery.isRefetching} onRefresh={refreshAll} tintColor={COLORS.terracotta} />
        }
      >
        <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}>
            <Pressable onPress={() => router.back()} style={{ padding: 6 }}>
              <ArrowLeft size={20} color={COLORS.espresso} />
            </Pressable>
            <View>
              <Text style={{ fontSize: 17, fontWeight: '800', color: COLORS.espresso }}>{b.service_name}</Text>
              <Text style={{ fontSize: 12, color: COLORS.taupe }}>{b.booking_code}</Text>
            </View>
          </View>
          <StatusPill status={b.status} />
        </View>

        {notice ? (
          <Card style={{ backgroundColor: COLORS.successBg, borderColor: '#C5DBC9' }}>
            <Text style={{ fontSize: 12, color: COLORS.success, fontWeight: '700' }}>{notice}</Text>
          </Card>
        ) : null}
        <ErrorBanner message={error} />

        {/* Customer Info */}
        <Card style={{ gap: 8 }}>
          <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
            <View style={{ flex: 1 }}>
              <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
                Customer: {b.customer_name}
              </Text>
              <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                {b.service_address_snapshot?.address_line1 || 'Pinned Service Address'}
              </Text>
            </View>
            {b.customer_phone ? (
              <Pressable
                onPress={() => Linking.openURL(`tel:${b.customer_phone}`)}
                style={{ padding: 9, backgroundColor: COLORS.sand, borderRadius: 8 }}
              >
                <Phone size={16} color={COLORS.espresso} />
              </Pressable>
            ) : null}
          </View>
          <Text style={{ fontSize: 12, color: COLORS.espresso }}>{b.problem_description}</Text>
          <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>
            Agreed Labour: ₹{b.agreed_labour_price || b.customer_proposed_labour_price}
          </Text>
        </Card>

        {/* Hardware Hub Pickup Token */}
        {(pickupsQuery.data || []).map((pk: any) => (
          <Card key={pk.id} style={{ backgroundColor: COLORS.sand, gap: 8 }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
              <QrCode size={18} color={COLORS.terracotta} />
              <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
                Hardware Pickup Token: {pk.token_code}
              </Text>
            </View>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Shop: {pk.shop?.name} · Status: {pk.status.toUpperCase()}
            </Text>
            {pk.items.map((it: any, idx: number) => (
              <Text key={idx} style={{ fontSize: 12, color: COLORS.espresso }}>
                • {it.quantity} × {it.product_name} ({it.unit})
              </Text>
            ))}
            {pk.status === 'generated' ? (
              <Button
                title="Confirm Material Received at Hub"
                onPress={async () => {
                  try {
                    await workdoApi.workerConfirmPickup(pk.token_code);
                    setNotice('Confirmed arrival at Hardware Hub. Ask store staff to verify token.');
                    refreshAll();
                  } catch (err: any) {
                    setError(err.message);
                  }
                }}
              />
            ) : pk.status === 'worker_confirmed' ? (
              <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.warning }}>
                Awaiting authorized Shop Staff / Admin verification of token {pk.token_code}.
              </Text>
            ) : null}
          </Card>
        ))}

        {/* Navigation & GPS Sharing */}
        <Card style={{ gap: 10 }}>
          <MapLocationPicker
            latitude={b.service_lat}
            longitude={b.service_lng}
            workerLocation={b.worker_live_location || undefined}
            height={170}
          />
          <View style={{ flexDirection: 'row', gap: 8 }}>
            <View style={{ flex: 1 }}>
              <Button
                title="Share GPS"
                variant="secondary"
                onPress={shareLiveGps}
                icon={<Navigation size={15} color={COLORS.espresso} />}
              />
            </View>
            {b.status === 'worker_assigned' ? (
              <View style={{ flex: 1 }}>
                <Button
                  title="Start Travel"
                  onPress={async () => {
                    await workdoApi.markEnRoute(b.id);
                    refreshAll();
                  }}
                />
              </View>
            ) : null}
            {['worker_assigned', 'worker_on_the_way'].includes(b.status) ? (
              <View style={{ flex: 1 }}>
                <Button
                  title="Mark Arrived"
                  onPress={async () => {
                    await workdoApi.markArrived(b.id);
                    refreshAll();
                  }}
                />
              </View>
            ) : null}
          </View>
        </Card>

        {/* Job-Start 4-Digit PIN Verification */}
        {['worker_assigned', 'worker_on_the_way', 'arrived'].includes(b.status) ? (
          <Card style={{ gap: 10 }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
              <KeyRound size={18} color={COLORS.terracotta} />
              <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
                Enter Customer 4-Digit Job PIN
              </Text>
            </View>
            <Input
              value={pin}
              onChangeText={setPin}
              keyboardType="number-pad"
              maxLength={4}
              placeholder="4-digit PIN"
            />
            <Button
              title="Verify PIN & Start Job"
              onPress={async () => {
                setError(null);
                try {
                  await workdoApi.verifyJobPin(b.id, pin.trim());
                  setPin('');
                  setNotice('PIN verified! Job started.');
                  refreshAll();
                } catch (err: any) {
                  setError(err.message);
                }
              }}
            />
          </Card>
        ) : null}

        {/* Additional Material Request */}
        {['worker_assigned', 'worker_on_the_way', 'arrived', 'job_started'].includes(b.status) ? (
          <Card style={{ gap: 10 }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
              <Package size={16} color={COLORS.terracotta} />
              <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
                Request Additional Materials
              </Text>
            </View>
            <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ gap: 8 }}>
              {(productsQuery.data || []).map((prod) => {
                const active = selectedProdId === prod.id;
                return (
                  <Pressable
                    key={prod.id}
                    onPress={() => setSelectedProdId(prod.id)}
                    style={{
                      padding: 8,
                      borderRadius: 8,
                      borderWidth: 1,
                      borderColor: active ? COLORS.terracotta : COLORS.borderWarm,
                      backgroundColor: active ? COLORS.instantBg : COLORS.alabaster,
                      maxWidth: 180,
                    }}
                  >
                    <Text numberOfLines={1} style={{ fontSize: 12, fontWeight: '700', color: COLORS.espresso }}>
                      {prod.name}
                    </Text>
                    <Text style={{ fontSize: 11, color: COLORS.taupe }}>₹{prod.selling_price} / {prod.unit}</Text>
                  </Pressable>
                );
              })}
            </ScrollView>
            <View style={{ flexDirection: 'row', gap: 8 }}>
              <View style={{ width: 90 }}>
                <Input label="Qty" value={extraQty} onChangeText={setExtraQty} keyboardType="number-pad" />
              </View>
              <View style={{ flex: 1 }}>
                <Input label="Reason" value={extraReason} onChangeText={setExtraReason} placeholder="Why extra part is needed" />
              </View>
            </View>
            <Button
              title="Send Approval Request to Customer"
              variant="secondary"
              onPress={async () => {
                if (!selectedProdId) {
                  setError('Select an additional hardware item first.');
                  return;
                }
                setError(null);
                try {
                  await workdoApi.requestAdditionalMaterials(
                    b.id,
                    [{ product_id: selectedProdId, quantity: Math.max(1, Number(extraQty) || 1) }],
                    extraReason || 'Required on site'
                  );
                  setNotice('Additional material request sent to customer for approval.');
                  setExtraReason('');
                } catch (err: any) {
                  setError(err.message);
                }
              }}
            />
          </Card>
        ) : null}

        {/* Job Completion & Labour Collection */}
        {b.status === 'job_started' ? (
          <Card style={{ gap: 10 }}>
            <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
              Complete Job &amp; Collect Labour Payment
            </Text>
            <Button
              title="Upload Completion Photo"
              variant="outline"
              onPress={uploadCompletionPhoto}
              icon={<Camera size={15} color={COLORS.espresso} />}
            />
            <Input
              label="Completion Notes"
              value={completionNotes}
              onChangeText={setCompletionNotes}
              placeholder="Summary of repairs completed..."
            />
            <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.taupe }}>Labour Payment Method</Text>
            <View style={{ flexDirection: 'row', gap: 8 }}>
              {(['cash', 'upi_direct'] as const).map((m) => (
                <Pressable
                  key={m}
                  onPress={() => setPaymentMethod(m)}
                  style={{
                    flex: 1,
                    padding: 10,
                    borderRadius: 8,
                    borderWidth: 1,
                    borderColor: paymentMethod === m ? COLORS.terracotta : COLORS.borderWarm,
                    backgroundColor: paymentMethod === m ? COLORS.instantBg : COLORS.white,
                    alignItems: 'center',
                  }}
                >
                  <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.espresso }}>
                    {m === 'cash' ? 'Cash Collected' : 'Direct UPI'}
                  </Text>
                </Pressable>
              ))}
            </View>
            <Button
              title="Confirm Payment & Close Job"
              onPress={async () => {
                setError(null);
                try {
                  await workdoApi.completeJob(b.id, {
                    completion_notes: completionNotes.trim() || undefined,
                    labour_payment_method: paymentMethod,
                    labour_paid: true,
                  });
                  setNotice('Job marked completed and earnings recorded!');
                  refreshAll();
                } catch (err: any) {
                  setError(err.message);
                }
              }}
              icon={<CheckCircle size={16} color={COLORS.white} />}
            />
          </Card>
        ) : null}
      </ScrollView>
    </SafeAreaView>
  );
}
