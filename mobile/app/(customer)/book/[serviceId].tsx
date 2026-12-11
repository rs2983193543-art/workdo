import React, { useEffect, useState } from 'react';
import { Image, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useLocalSearchParams, useRouter } from 'expo-router';
import * as ImagePicker from 'expo-image-picker';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowLeft, Camera, MapPin, Package, Send } from 'lucide-react-native';
import { workdoApi } from '../../../src/api/services';
import { Button, Card, ErrorBanner, Input, LoadingState } from '../../../src/components/UI';
import { VoiceRecorder } from '../../../src/components/VoiceRecorder';
import { useLocationCartStore } from '../../../src/store/locationCartStore';
import { COLORS } from '../../../src/theme/tokens';

const TIME_SLOTS = ['As soon as possible', 'Within 2 hours', 'Today Evening (5 PM)', 'Tomorrow Morning (10 AM)'];

export default function BookServiceScreen() {
  const { serviceId } = useLocalSearchParams<{ serviceId: string }>();
  const router = useRouter();
  const queryClient = useQueryClient();
  const { location, cart, clearCart } = useLocationCartStore();

  const serviceQuery = useQuery({
    queryKey: ['service', serviceId],
    queryFn: () => workdoApi.getServiceDetail(String(serviceId)),
    enabled: Boolean(serviceId),
  });

  const [description, setDescription] = useState('');
  const [instructions, setInstructions] = useState('');
  const [preferredTime, setPreferredTime] = useState(TIME_SLOTS[0]);
  const [proposedPrice, setProposedPrice] = useState('');
  const [photos, setPhotos] = useState<string[]>([]);
  const [voiceNote, setVoiceNote] = useState<{ uri: string; durationSeconds: number } | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (serviceQuery.data && !proposedPrice) {
      setProposedPrice(String(serviceQuery.data.base_price_min));
    }
  }, [serviceQuery.data, proposedPrice]);

  const pickPhoto = async () => {
    const res = await ImagePicker.launchImageLibraryAsync({
      mediaTypes: ['images'],
      quality: 0.75,
    });
    if (!res.canceled && res.assets[0]?.uri) {
      setPhotos((prev) => [...prev, res.assets[0].uri]);
    }
  };

  const materialTotal = cart.reduce((sum, i) => sum + i.product.selling_price * i.quantity, 0);
  const platformFee = serviceQuery.data?.platform_fee || 0;
  const labourPrice = Number(proposedPrice || 0);

  const handleSubmit = async () => {
    if (!serviceQuery.data) return;
    if (description.trim().length < 5) {
      setError('Please describe the problem briefly (at least 5 characters).');
      return;
    }
    if (!labourPrice || labourPrice <= 0) {
      setError('Please enter a valid proposed labour offer amount.');
      return;
    }

    setError(null);
    setSubmitting(true);
    try {
      const booking = await workdoApi.createBooking({
        service_id: serviceQuery.data.id,
        address_id: location.addressId,
        service_address_snapshot: {
          label: location.addressLabel,
          address_line1: location.addressLine1,
        },
        service_lat: location.latitude,
        service_lng: location.longitude,
        problem_description: description.trim(),
        written_instructions: instructions.trim() || undefined,
        preferred_time: preferredTime,
        customer_proposed_labour_price: labourPrice,
        materials: cart.map((i) => ({ product_id: i.product.id, quantity: i.quantity })),
      });

      for (const uri of photos) {
        await workdoApi.uploadBookingPhoto(booking.id, uri, 'problem_photo');
      }
      if (voiceNote) {
        await workdoApi.uploadVoiceNote(booking.id, voiceNote.uri, voiceNote.durationSeconds);
      }

      clearCart();
      queryClient.invalidateQueries({ queryKey: ['bookings'] });
      router.replace(`/(customer)/booking/${booking.id}`);
    } catch (err: any) {
      setError(err.message || 'Could not submit booking.');
    } finally {
      setSubmitting(false);
    }
  };

  if (serviceQuery.isLoading || !serviceQuery.data) {
    return (
      <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
        <LoadingState label="Loading service details..." />
      </SafeAreaView>
    );
  }

  const svc = serviceQuery.data;

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView contentContainerStyle={{ padding: 16, gap: 14, paddingBottom: 36 }}>
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12 }}>
          <Pressable onPress={() => router.back()} style={{ padding: 6 }}>
            <ArrowLeft size={20} color={COLORS.espresso} />
          </Pressable>
          <View style={{ flex: 1 }}>
            <Text style={{ fontSize: 18, fontWeight: '800', color: COLORS.espresso }}>{svc.name}</Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Typical labour range ₹{svc.base_price_min} – ₹{svc.base_price_max}
            </Text>
          </View>
        </View>

        <ErrorBanner message={error} />

        {/* Selected Location */}
        <Pressable onPress={() => router.push('/(customer)/location')}>
          <Card style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10, flex: 1 }}>
              <MapPin size={18} color={COLORS.terracotta} />
              <View style={{ flex: 1 }}>
                <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>{location.addressLabel}</Text>
                <Text numberOfLines={1} style={{ fontSize: 12, color: COLORS.taupe }}>{location.addressLine1}</Text>
              </View>
            </View>
            <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>Change</Text>
          </Card>
        </Pressable>

        {/* Problem Details */}
        <Card style={{ gap: 12 }}>
          <Input
            label="Problem Description"
            value={description}
            onChangeText={setDescription}
            multiline
            numberOfLines={3}
            placeholder="Describe what needs repair or installation..."
          />
          <Input
            label="Written Instructions (Optional)"
            value={instructions}
            onChangeText={setInstructions}
            placeholder="Gate code, floor number, tools needed..."
          />
        </Card>

        {/* 15s Voice Note */}
        <VoiceRecorder value={voiceNote} onChange={setVoiceNote} />

        {/* Problem Photos */}
        <Card style={{ gap: 10 }}>
          <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
            <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>
              Problem Photographs ({photos.length})
            </Text>
            <Pressable onPress={pickPhoto} style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}>
              <Camera size={15} color={COLORS.terracotta} />
              <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>Add Photo</Text>
            </Pressable>
          </View>
          {photos.length > 0 ? (
            <ScrollView horizontal contentContainerStyle={{ gap: 8 }}>
              {photos.map((uri, idx) => (
                <Image
                  key={`${uri}-${idx}`}
                  source={{ uri }}
                  style={{ width: 72, height: 72, borderRadius: 8, borderWidth: 1, borderColor: COLORS.borderWarm }}
                />
              ))}
            </ScrollView>
          ) : null}
        </Card>

        {/* Preferred Time */}
        <Card style={{ gap: 10 }}>
          <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>Preferred Time</Text>
          <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 8 }}>
            {TIME_SLOTS.map((slot) => {
              const active = preferredTime === slot;
              return (
                <Pressable
                  key={slot}
                  onPress={() => setPreferredTime(slot)}
                  style={{
                    paddingHorizontal: 10,
                    paddingVertical: 7,
                    borderRadius: 8,
                    backgroundColor: active ? COLORS.terracotta : COLORS.sand,
                  }}
                >
                  <Text style={{ fontSize: 11, fontWeight: '700', color: active ? COLORS.white : COLORS.espresso }}>
                    {slot}
                  </Text>
                </Pressable>
              );
            })}
          </View>
        </Card>

        {/* Hardware Materials */}
        <Card style={{ gap: 8 }}>
          <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
              <Package size={16} color={COLORS.terracotta} />
              <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>
                Hardware Hub Materials ({cart.reduce((s, i) => s + i.quantity, 0)})
              </Text>
            </View>
            <Pressable onPress={() => router.push('/(customer)/hardware')}>
              <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>Browse Store</Text>
            </Pressable>
          </View>
          {cart.map((c) => (
            <Text key={c.product.id} style={{ fontSize: 12, color: COLORS.taupe }}>
              {c.quantity} × {c.product.name} — ₹{(c.product.selling_price * c.quantity).toFixed(2)}
            </Text>
          ))}
        </Card>

        {/* Price Offer & Split Summary */}
        <Card style={{ gap: 10 }}>
          <Input
            label="Your Proposed Labour Offer (INR)"
            value={proposedPrice}
            onChangeText={setProposedPrice}
            keyboardType="numeric"
            placeholder="e.g. 350"
          />
          <View style={{ borderTopWidth: 1, borderTopColor: COLORS.borderWarm, paddingTop: 10, gap: 4 }}>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Hardware Materials (Online): ₹{materialTotal.toFixed(2)}
            </Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Workdo Platform Fee (Online): ₹{platformFee.toFixed(2)}
            </Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Worker Labour Offer (Cash / Direct UPI): ₹{labourPrice.toFixed(2)}
            </Text>
            <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso, marginTop: 4 }}>
              Estimated Total: ₹{(materialTotal + platformFee + labourPrice).toFixed(2)}
            </Text>
          </View>
        </Card>

        <Button
          title="Broadcast Request to Nearby Workers"
          onPress={handleSubmit}
          loading={submitting}
          icon={<Send size={16} color={COLORS.white} />}
        />
      </ScrollView>
    </SafeAreaView>
  );
}
