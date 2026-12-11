import React from 'react';
import { Text, View } from 'react-native';
import MapView, { Marker, Polyline } from 'react-native-maps';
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
  height = 240,
}: MapLocationPickerProps) {
  return (
    <View
      style={{
        height,
        borderRadius: 12,
        overflow: 'hidden',
        borderWidth: 1,
        borderColor: COLORS.borderWarm,
      }}
    >
      <MapView
        style={{ flex: 1 }}
        region={{
          latitude,
          longitude,
          latitudeDelta: 0.025,
          longitudeDelta: 0.025,
        }}
        onPress={(e) => {
          if (draggable && onChange) {
            onChange(e.nativeEvent.coordinate);
          }
        }}
      >
        <Marker
          coordinate={{ latitude, longitude }}
          draggable={draggable}
          title="Service Address"
          pinColor={COLORS.terracotta}
          onDragEnd={(e) => {
            if (onChange) onChange(e.nativeEvent.coordinate);
          }}
        />
        {workerLocation ? (
          <>
            <Marker
              coordinate={workerLocation}
              title="WORKDO Partner"
              pinColor={COLORS.success}
            />
            <Polyline
              coordinates={[workerLocation, { latitude, longitude }]}
              strokeColor={COLORS.terracotta}
              strokeWidth={3}
            />
          </>
        ) : null}
      </MapView>
      <View style={{ backgroundColor: COLORS.white, paddingHorizontal: 10, paddingVertical: 6 }}>
        <Text style={{ fontSize: 11, color: COLORS.taupe }}>
          {draggable ? 'Tap map or drag pin to refine exact service spot' : 'Live GPS coordinates'} ·{' '}
          {latitude.toFixed(4)}, {longitude.toFixed(4)}
        </Text>
      </View>
    </View>
  );
}
