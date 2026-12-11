import React, { useState } from 'react';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import * as Location from 'expo-location';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowLeft, Crosshair, MapPin, Plus, Trash2 } from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { MapLocationPicker } from '../../src/components/MapLocationPicker';
import { Button, Card, ErrorBanner, Input } from '../../src/components/UI';
import { useLocationCartStore } from '../../src/store/locationCartStore';
import { COLORS } from '../../src/theme/tokens';

export default function LocationScreen() {
  const router = useRouter();
  const queryClient = useQueryClient();
  const { location, setLocation } = useLocationCartStore();

  const [coords, setCoords] = useState({ latitude: location.latitude, longitude: location.longitude });
  const [label, setLabel] = useState('Home');
  const [line1, setLine1] = useState('');
  const [landmark, setLandmark] = useState('');
  const [city, setCity] = useState('Gwalior');
  const [postalCode, setPostalCode] = useState('474005');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const addressesQuery = useQuery({
    queryKey: ['addresses'],
    queryFn: workdoApi.getAddresses,
  });

  const detectGps = async () => {
    setError(null);
    try {
      const { status } = await Location.requestForegroundPermissionsAsync();
      if (status !== 'granted') {
        setError('Location permission denied. You can still pin manually on the map.');
        return;
      }
      const pos = await Location.getCurrentPositionAsync({ accuracy: Location.Accuracy.Balanced });
      setCoords({ latitude: pos.coords.latitude, longitude: pos.coords.longitude });
    } catch {
      setError('Unable to read GPS coordinates on this device.');
    }
  };

  const handleSaveAddress = async () => {
    if (!line1.trim()) {
      setError('Please enter your street/house address line.');
      return;
    }
    setError(null);
    setSaving(true);
    try {
      const saved = await workdoApi.createAddress({
        label: label.trim() || 'Home',
        address_line1: line1.trim(),
        landmark: landmark.trim() || undefined,
        city,
        state: 'Madhya Pradesh',
        postal_code: postalCode,
        latitude: coords.latitude,
        longitude: coords.longitude,
        is_default: true,
      });
      setLocation({
        latitude: saved.latitude,
        longitude: saved.longitude,
        addressLabel: saved.label,
        addressLine1: saved.address_line1,
        addressId: saved.id,
      });
      queryClient.invalidateQueries({ queryKey: ['addresses'] });
      router.back();
    } catch (err: any) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  };

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView contentContainerStyle={{ padding: 16, gap: 16, paddingBottom: 32 }}>
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12 }}>
          <Pressable onPress={() => router.back()} style={{ padding: 6 }}>
            <ArrowLeft size={20} color={COLORS.espresso} />
          </Pressable>
          <Text style={{ fontSize: 18, fontWeight: '800', color: COLORS.espresso }}>
            Service Location &amp; Saved Addresses
          </Text>
        </View>

        <ErrorBanner message={error} />

        <MapLocationPicker
          latitude={coords.latitude}
          longitude={coords.longitude}
          draggable
          onChange={setCoords}
        />

        <Button
          title="Detect Current GPS Location"
          variant="secondary"
          onPress={detectGps}
          icon={<Crosshair size={16} color={COLORS.espresso} />}
        />

        <Button
          title="Confirm Pinned Coordinates for Booking"
          onPress={() => {
            setLocation({
              latitude: coords.latitude,
              longitude: coords.longitude,
              addressLabel: 'Pinned Map Spot',
              addressLine1: `Lat ${coords.latitude.toFixed(4)}, Lng ${coords.longitude.toFixed(4)}`,
            });
            router.back();
          }}
        />

        <Card style={{ gap: 12 }}>
          <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
            Save New Address
          </Text>
          <View style={{ flexDirection: 'row', gap: 8 }}>
            {['Home', 'Work', 'Other'].map((tag) => (
              <Pressable
                key={tag}
                onPress={() => setLabel(tag)}
                style={{
                  paddingHorizontal: 12,
                  paddingVertical: 6,
                  borderRadius: 8,
                  backgroundColor: label === tag ? COLORS.terracotta : COLORS.sand,
                }}
              >
                <Text style={{ fontSize: 12, fontWeight: '700', color: label === tag ? COLORS.white : COLORS.espresso }}>
                  {tag}
                </Text>
              </Pressable>
            ))}
          </View>
          <Input label="Flat / House / Street" value={line1} onChangeText={setLine1} placeholder="e.g. 24 Patel Nagar, City Center" />
          <Input label="Landmark (Optional)" value={landmark} onChangeText={setLandmark} placeholder="Near MITS Gate" />
          <View style={{ flexDirection: 'row', gap: 10 }}>
            <View style={{ flex: 1 }}>
              <Input label="City" value={city} onChangeText={setCity} />
            </View>
            <View style={{ flex: 1 }}>
              <Input label="PIN Code" value={postalCode} onChangeText={setPostalCode} keyboardType="number-pad" />
            </View>
          </View>
          <Button
            title="Save & Use Address"
            onPress={handleSaveAddress}
            loading={saving}
            icon={<Plus size={16} color={COLORS.white} />}
          />
        </Card>

        <View style={{ gap: 10 }}>
          <Text style={{ fontSize: 15, fontWeight: '800', color: COLORS.espresso }}>Saved Addresses</Text>
          {(addressesQuery.data || []).map((addr) => (
            <Card key={addr.id} style={{ gap: 8 }}>
              <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}>
                  <MapPin size={15} color={COLORS.terracotta} />
                  <Text style={{ fontWeight: '700', color: COLORS.espresso }}>{addr.label}</Text>
                </View>
                <Pressable
                  onPress={async () => {
                    await workdoApi.deleteAddress(addr.id);
                    addressesQuery.refetch();
                  }}
                >
                  <Trash2 size={15} color={COLORS.taupe} />
                </Pressable>
              </View>
              <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                {addr.address_line1}, {addr.city} {addr.postal_code}
              </Text>
              <Button
                title="Use This Address"
                variant="outline"
                onPress={() => {
                  setLocation({
                    latitude: addr.latitude,
                    longitude: addr.longitude,
                    addressLabel: addr.label,
                    addressLine1: addr.address_line1,
                    addressId: addr.id,
                  });
                  router.back();
                }}
              />
            </Card>
          ))}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
