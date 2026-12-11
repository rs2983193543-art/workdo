import React from 'react';
import { Pressable, Text, View } from 'react-native';
import { MapPin, Navigation } from 'lucide-react-native';
import { COLORS } from '../theme/tokens';

interface MapLocationPickerProps {
  latitude: number;
  longitude: number;
  workerLocation?: { latitude: number; longitude: number } | null;
  draggable?: boolean;
  onChange?: (coords: { latitude: number; longitude: number }) => void;
  height?: number;
}

export function MapLocationPicker({
  latitude,
  longitude,
  workerLocation,
  draggable = false,
  onChange,
  height = 200,
}: MapLocationPickerProps) {
  return (
    <View
      style={{
        height,
        borderRadius: 12,
        borderWidth: 1,
        borderColor: COLORS.borderWarm,
        backgroundColor: COLORS.sand,
        padding: 16,
        justifyContent: 'space-between',
      }}
    >
      <View style={{ flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
          <MapPin size={18} color={COLORS.terracotta} />
          <Text style={{ fontWeight: '700', color: COLORS.espresso, fontSize: 13 }}>
            Pinned Service Location
          </Text>
        </View>
        <Text style={{ fontSize: 11, color: COLORS.taupe }}>
          {latitude.toFixed(4)}, {longitude.toFixed(4)}
        </Text>
      </View>

      {workerLocation ? (
        <View
          style={{
            backgroundColor: COLORS.white,
            padding: 10,
            borderRadius: 8,
            borderWidth: 1,
            borderColor: COLORS.borderWarm,
            flexDirection: 'row',
            alignItems: 'center',
            gap: 8,
          }}
        >
          <Navigation size={15} color={COLORS.success} />
          <Text style={{ fontSize: 12, color: COLORS.espresso }}>
            Partner Live GPS: {workerLocation.latitude.toFixed(4)}, {workerLocation.longitude.toFixed(4)}
          </Text>
        </View>
      ) : null}

      {draggable && onChange ? (
        <View style={{ flexDirection: 'row', gap: 8 }}>
          <Pressable
            onPress={() => onChange({ latitude: latitude + 0.002, longitude })}
            style={{ backgroundColor: COLORS.white, paddingHorizontal: 10, paddingVertical: 6, borderRadius: 6 }}
          >
            <Text style={{ fontSize: 11, fontWeight: '600', color: COLORS.espresso }}>Nudge North</Text>
          </Pressable>
          <Pressable
            onPress={() => onChange({ latitude, longitude: longitude + 0.002 })}
            style={{ backgroundColor: COLORS.white, paddingHorizontal: 10, paddingVertical: 6, borderRadius: 6 }}
          >
            <Text style={{ fontSize: 11, fontWeight: '600', color: COLORS.espresso }}>Nudge East</Text>
          </Pressable>
        </View>
      ) : null}
    </View>
  );
}
