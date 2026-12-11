import React, { useState } from 'react';
import { Linking, Pressable, RefreshControl, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useQuery } from '@tanstack/react-query';
import { ArrowLeft, KeyRound, Phone, ShieldAlert, Star } from 'lucide-react-native';
import { workdoApi } from '../../../src/api/services';
import { MapLocationPicker } from '../../../src/components/MapLocationPicker';
import { Button, Card, ErrorBanner, Input, LoadingState, StatusPill } from '../../../src/components/UI';
import { COLORS } from '../../../src/theme/tokens';

export default function CustomerBookingDetailScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const bookingId = String(id);

  const [counterPrice, setCounterPrice] = useState('');
  const [counterMsg, setCounterMsg] = useState('');
  const [cancelReason, setCancelReason] = useState('');
  const [rating, setRating] = useState(5);
  const [reviewComment, setReviewComment] = useState('');
  const [complaintSubject, setComplaintSubject] = useState('');
  const [complaintDesc, setComplaintDesc] = useState('');
  const [razorpayPrompt, setRazorpayPrompt] = useState<any>(null);
  const [manualSig, setManualSig] = useState('');
  const [manualPayId, setManualPayId] = useState('pay_rzp_checkout_ref');
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const bookingQuery = useQuery({
    queryKey: ['booking', bookingId],
    queryFn: () => workdoApi.getBooking(bookingId),
    enabled: Boolean(bookingId),
    refetchInterval: 8000,
  });

  const addMatQuery = useQuery({
    queryKey: ['additionalMaterials', bookingId],
    queryFn: () => workdoApi.getBookingAdditionalMaterials(bookingId),
    enabled: Boolean(bookingId),
  });

  const refreshAll = () => {
    bookingQuery.refetch();
    addMatQuery.refetch();
  };

  if (bookingQuery.isLoading || !bookingQuery.data) {
    return (
      <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
        <LoadingState label="Loading booking details..." />
      </SafeAreaView>
    );
  }

  const b = bookingQuery.data;
  const openForBidding = ['pending', 'matching', 'negotiating'].includes(b.status);
  const paymentSummary = b.payment_summary;

  const startOnlinePayment = async () => {
    setError(null);
    setNotice(null);
    try {
      const unpaidOnline = (paymentSummary?.components || [])
        .filter((c) => ['material', 'platform_fee', 'additional_material'].includes(c.component) && c.status !== 'paid')
        .map((c) => c.component);
      if (unpaidOnline.length === 0) {
        setNotice('All online material & platform fees are already paid.');
        return;
      }
      const ord = await workdoApi.createRazorpayOrder(
        b.id,
        unpaidOnline,
        `mob-${b.id}-${Date.now()}`
      );
      setRazorpayPrompt(ord);
    } catch (err: any) {
      setError(err.message);
    }
  };

  const confirmRazorpaySignature = async () => {
    if (!razorpayPrompt) return;
    setError(null);
    try {
      await workdoApi.verifyRazorpayPayment({
        booking_id: b.id,
        razorpay_order_id: razorpayPrompt.gateway_order_id,
        razorpay_payment_id: manualPayId.trim(),
        razorpay_signature: manualSig.trim(),
      });
      setRazorpayPrompt(null);
      setNotice('Online payment verified and recorded.');
      refreshAll();
    } catch (err: any) {
      setError(err.message);
    }
  };

  const payWorkerDirectUpi = async () => {
    setError(null);
    try {
      const res = await workdoApi.recordLabourPayment(
        b.id,
        'upi_direct',
        `lab-upi-${b.id}-${Date.now()}`,
        false
      );
      if (res.upi_link) {
        await Linking.openURL(res.upi_link).catch(() => {
          setNotice(`UPI Link ready: ${res.upi_link}`);
        });
      } else {
        setNotice('Worker direct UPI payment initiated.');
      }
      refreshAll();
    } catch (err: any) {
      setError(err.message);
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
        <View style={{ flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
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

        {/* Secure 4-Digit Job Start PIN (Customer Only) */}
        {b.job_pin ? (
          <Card style={{ backgroundColor: COLORS.instantBg, borderColor: '#F2CBBF', gap: 6 }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
              <KeyRound size={18} color={COLORS.terracotta} />
              <Text style={{ fontSize: 13, fontWeight: '800', color: COLORS.espresso }}>
                Your Secure Job-Start PIN: {b.job_pin}
              </Text>
            </View>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Share this 4-digit PIN with {b.worker_name || 'your partner'} only when they arrive to start work.
            </Text>
          </Card>
        ) : null}

        {/* Live Worker Tracking Map */}
        {b.worker_id ? (
          <Card style={{ gap: 10 }}>
            <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
              <View>
                <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
                  Partner: {b.worker_name} ({b.worker_rating} ★)
                </Text>
                {b.worker_live_location ? (
                  <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                    {b.worker_live_location.distance_km} km away · ETA ~{b.worker_live_location.eta_minutes} min
                  </Text>
                ) : null}
              </View>
              {b.worker_phone ? (
                <Pressable
                  onPress={() => Linking.openURL(`tel:${b.worker_phone}`)}
                  style={{ padding: 9, backgroundColor: COLORS.sand, borderRadius: 8 }}
                >
                  <Phone size={16} color={COLORS.espresso} />
                </Pressable>
              ) : null}
            </View>
            <MapLocationPicker
              latitude={b.service_lat}
              longitude={b.service_lng}
              workerLocation={b.worker_live_location || undefined}
              height={190}
            />
          </Card>
        ) : null}

        {/* Hardware Pickup Info */}
        {b.pickup_token ? (
          <Card style={{ gap: 6 }}>
            <Text style={{ fontSize: 13, fontWeight: '800', color: COLORS.espresso }}>
              Hardware Hub Order · {b.pickup_token.order_code}
            </Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Pickup Token: {b.pickup_token.token_code} · Status: {b.pickup_token.status.toUpperCase()}
            </Text>
            {b.pickup_token.items.map((item) => (
              <Text key={item.product_id} style={{ fontSize: 12, color: COLORS.espresso }}>
                • {item.quantity} × {item.name} (₹{item.line_total})
              </Text>
            ))}
          </Card>
        ) : null}

        {/* Additional Material Requests from Worker */}
        {(addMatQuery.data || []).filter((r: any) => r.status === 'pending_customer_approval').map((req: any) => (
          <Card key={req.id} style={{ backgroundColor: COLORS.warningBg, gap: 8 }}>
            <Text style={{ fontSize: 13, fontWeight: '800', color: COLORS.espresso }}>
              Additional Material Request · ₹{req.total_amount}
            </Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>{req.reason || 'Required on site'}</Text>
            {req.items_json.map((it: any) => (
              <Text key={it.product_id} style={{ fontSize: 12, color: COLORS.espresso }}>
                • {it.quantity} × {it.name} (₹{it.line_total})
              </Text>
            ))}
            <View style={{ flexDirection: 'row', gap: 10 }}>
              <View style={{ flex: 1 }}>
                <Button
                  title="Approve"
                  onPress={async () => {
                    await workdoApi.approveAdditionalMaterial(req.id);
                    refreshAll();
                  }}
                />
              </View>
              <View style={{ flex: 1 }}>
                <Button
                  title="Reject"
                  variant="outline"
                  onPress={async () => {
                    await workdoApi.rejectAdditionalMaterial(req.id);
                    refreshAll();
                  }}
                />
              </View>
            </View>
          </Card>
        ))}

        {/* Negotiation History & Actions */}
        <Card style={{ gap: 10 }}>
          <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>Negotiation History</Text>
          {b.offers.map((offer) => (
            <View
              key={offer.id}
              style={{
                padding: 10,
                borderRadius: 8,
                backgroundColor: COLORS.alabaster,
                borderWidth: 1,
                borderColor: COLORS.borderWarm,
                gap: 6,
              }}
            >
              <View style={{ flexDirection: 'row', justifyContent: 'space-between' }}>
                <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.espresso }}>
                  Round {offer.round_number} · {offer.offered_by_role.toUpperCase()} ({offer.offered_by_name || 'User'})
                </Text>
                <Text style={{ fontSize: 13, fontWeight: '800', color: COLORS.terracotta }}>
                  ₹{offer.offered_labour_price}
                </Text>
              </View>
              {offer.message ? <Text style={{ fontSize: 12, color: COLORS.taupe }}>{offer.message}</Text> : null}
              <Text style={{ fontSize: 11, color: COLORS.taupe }}>Status: {offer.status.toUpperCase()}</Text>
              {openForBidding && offer.status === 'pending' && offer.offered_by_role === 'worker' ? (
                <View style={{ flexDirection: 'row', gap: 8, marginTop: 4 }}>
                  <View style={{ flex: 1 }}>
                    <Button
                      title="Accept Offer"
                      onPress={async () => {
                        await workdoApi.acceptOffer(b.id, offer.id);
                        refreshAll();
                      }}
                    />
                  </View>
                  <View style={{ flex: 1 }}>
                    <Button
                      title="Reject"
                      variant="outline"
                      onPress={async () => {
                        await workdoApi.rejectOffer(b.id, offer.id);
                        refreshAll();
                      }}
                    />
                  </View>
                </View>
              ) : null}
            </View>
          ))}

          {openForBidding ? (
            <View style={{ gap: 8, marginTop: 4 }}>
              <Input
                label="Submit Updated Offer (INR)"
                value={counterPrice}
                onChangeText={setCounterPrice}
                keyboardType="numeric"
                placeholder="e.g. 340"
              />
              <Input
                placeholder="Note for nearby partners (optional)"
                value={counterMsg}
                onChangeText={setCounterMsg}
              />
              <Button
                title="Send Price Offer"
                variant="secondary"
                onPress={async () => {
                  const p = Number(counterPrice);
                  if (!p) return;
                  await workdoApi.submitOffer(b.id, p, counterMsg || undefined);
                  setCounterPrice('');
                  setCounterMsg('');
                  refreshAll();
                }}
              />
            </View>
          ) : null}
        </Card>

        {/* Split Payments */}
        {paymentSummary ? (
          <Card style={{ gap: 10 }}>
            <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>Split Payment Breakdown</Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Hardware Material Charges: ₹{paymentSummary.material_amount.toFixed(2)}
            </Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Workdo Platform Fee: ₹{paymentSummary.platform_fee_amount.toFixed(2)}
            </Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Worker Labour Charges: ₹{paymentSummary.labour_amount.toFixed(2)} ({paymentSummary.labour_status.toUpperCase()})
            </Text>
            <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>
              Online Paid: ₹{paymentSummary.online_paid_amount.toFixed(2)} · Online Due: ₹{paymentSummary.online_due_amount.toFixed(2)}
            </Text>

            {paymentSummary.online_due_amount > 0 ? (
              <Button title="Pay Materials & Platform Fee via Razorpay" onPress={startOnlinePayment} />
            ) : null}

            {razorpayPrompt ? (
              <View style={{ gap: 8, padding: 10, backgroundColor: COLORS.sand, borderRadius: 8 }}>
                <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.espresso }}>
                  Razorpay Order Ready: {razorpayPrompt.gateway_order_id} (₹{razorpayPrompt.amount})
                </Text>
                <Text style={{ fontSize: 11, color: COLORS.taupe }}>
                  {razorpayPrompt.sandbox_mode
                    ? 'Sandbox Mode: Provide valid Razorpay checkout payment ID & HMAC signature verified by backend.'
                    : 'Complete Razorpay Checkout SDK and submit gateway confirmation.'}
                </Text>
                <Input label="Razorpay Payment ID" value={manualPayId} onChangeText={setManualPayId} />
                <Input label="Razorpay HMAC Signature" value={manualSig} onChangeText={setManualSig} placeholder="Paste verified signature" />
                <Button title="Verify Payment Signature" onPress={confirmRazorpaySignature} />
              </View>
            ) : null}

            {b.worker_id && paymentSummary.labour_status !== 'paid' ? (
              <Button title="Pay Worker Labour via Direct UPI" variant="secondary" onPress={payWorkerDirectUpi} />
            ) : null}
          </Card>
        ) : null}

        {/* Cancel Pending Booking */}
        {['pending', 'matching', 'negotiating', 'worker_assigned', 'material_pickup_pending'].includes(b.status) ? (
          <Card style={{ gap: 8 }}>
            <Input
              label="Cancel Booking"
              value={cancelReason}
              onChangeText={setCancelReason}
              placeholder="Reason for cancellation..."
            />
            <Button
              title="Cancel Booking"
              variant="danger"
              onPress={async () => {
                if (cancelReason.trim().length < 3) {
                  setError('Enter a brief cancellation reason.');
                  return;
                }
                await workdoApi.cancelBooking(b.id, cancelReason.trim());
                refreshAll();
              }}
            />
          </Card>
        ) : null}

        {/* Rating after completion */}
        {b.status === 'job_completed' ? (
          <Card style={{ gap: 10 }}>
            <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>Rate Your Service Partner</Text>
            <View style={{ flexDirection: 'row', gap: 10 }}>
              {[1, 2, 3, 4, 5].map((n) => (
                <Pressable key={n} onPress={() => setRating(n)}>
                  <Star size={24} color={COLORS.ochre} fill={n <= rating ? COLORS.ochre : 'none'} />
                </Pressable>
              ))}
            </View>
            <Input value={reviewComment} onChangeText={setReviewComment} placeholder="Share feedback about work quality..." />
            <Button
              title="Submit Rating"
              onPress={async () => {
                try {
                  await workdoApi.submitReview(b.id, rating, reviewComment || undefined);
                  setNotice('Thank you for reviewing your WORKDO partner.');
                } catch (err: any) {
                  setError(err.message);
                }
              }}
            />
          </Card>
        ) : null}

        {/* Support / Complaint */}
        <Card style={{ gap: 8 }}>
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}>
            <ShieldAlert size={16} color={COLORS.taupe} />
            <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>Need Support or Raise Dispute</Text>
          </View>
          <Input value={complaintSubject} onChangeText={setComplaintSubject} placeholder="Issue subject" />
          <Input value={complaintDesc} onChangeText={setComplaintDesc} placeholder="Describe the issue..." />
          <Button
            title="Submit Support Ticket"
            variant="outline"
            onPress={async () => {
              if (!complaintSubject.trim() || !complaintDesc.trim()) return;
              await workdoApi.submitComplaint(b.id, complaintSubject.trim(), complaintDesc.trim());
              setComplaintSubject('');
              setComplaintDesc('');
              setNotice('Support complaint submitted to Admin desk.');
            }}
          />
        </Card>
      </ScrollView>
    </SafeAreaView>
  );
}
