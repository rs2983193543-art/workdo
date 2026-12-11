import React, { useState } from 'react';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { useQuery } from '@tanstack/react-query';
import { Bell, Heart, LogOut, MapPin, User } from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { Button, Card, Input } from '../../src/components/UI';
import { useAuthStore } from '../../src/store/authStore';
import { COLORS } from '../../src/theme/tokens';

export default function CustomerProfileScreen() {
  const router = useRouter();
  const { user, refreshUser, logout } = useAuthStore();
  const [fullName, setFullName] = useState(user?.full_name || '');
  const [savedMsg, setSavedMsg] = useState<string | null>(null);

  const notificationsQuery = useQuery({
    queryKey: ['notifications'],
    queryFn: workdoApi.getNotifications,
  });

  const favouritesQuery = useQuery({
    queryKey: ['favourites'],
    queryFn: workdoApi.getFavourites,
  });

  const handleSave = async () => {
    if (!fullName.trim()) return;
    await workdoApi.updateMe({ full_name: fullName.trim() });
    await refreshUser();
    setSavedMsg('Profile updated.');
  };

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView contentContainerStyle={{ padding: 16, gap: 16, paddingBottom: 32 }}>
        <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>Account &amp; Notifications</Text>

        <Card style={{ gap: 12 }}>
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}>
            <User size={20} color={COLORS.terracotta} />
            <View>
              <Text style={{ fontSize: 15, fontWeight: '700', color: COLORS.espresso }}>{user?.full_name}</Text>
              <Text style={{ fontSize: 12, color: COLORS.taupe }}>{user?.phone}</Text>
            </View>
          </View>
          <Input label="Display Name" value={fullName} onChangeText={setFullName} />
          {savedMsg ? <Text style={{ fontSize: 12, color: COLORS.success }}>{savedMsg}</Text> : null}
          <Button title="Save Profile" onPress={handleSave} />
          <Button
            title="Manage Saved Addresses"
            variant="outline"
            onPress={() => router.push('/(customer)/location')}
            icon={<MapPin size={15} color={COLORS.espresso} />}
          />
        </Card>

        <Card style={{ gap: 10 }}>
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
            <Heart size={16} color={COLORS.terracotta} />
            <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>
              Favourite Partners ({(favouritesQuery.data || []).length})
            </Text>
          </View>
          {(favouritesQuery.data || []).length === 0 ? (
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>Tap the heart icon on any nearby worker to save them here.</Text>
          ) : (
            (favouritesQuery.data || []).map((f: any) => (
              <View key={f.worker_user_id} style={{ paddingVertical: 6, borderTopWidth: 1, borderTopColor: COLORS.borderWarm }}>
                <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>{f.full_name}</Text>
                <Text style={{ fontSize: 12, color: COLORS.taupe }}>{f.service_area} · {f.rating_avg} ★</Text>
              </View>
            ))
          )}
        </Card>

        <Card style={{ gap: 10 }}>
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
            <Bell size={16} color={COLORS.terracotta} />
            <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>Notifications</Text>
          </View>
          {(notificationsQuery.data || []).slice(0, 10).map((n: any) => (
            <Pressable
              key={n.id}
              onPress={async () => {
                if (!n.is_read) {
                  await workdoApi.markNotificationRead(n.id);
                  notificationsQuery.refetch();
                }
              }}
              style={{
                padding: 10,
                borderRadius: 8,
                backgroundColor: n.is_read ? COLORS.alabaster : COLORS.instantBg,
              }}
            >
              <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>{n.title}</Text>
              <Text style={{ fontSize: 12, color: COLORS.taupe }}>{n.body}</Text>
            </Pressable>
          ))}
        </Card>

        <Button
          title="Sign Out"
          variant="danger"
          onPress={async () => {
            await logout();
            router.replace('/(auth)/login');
          }}
          icon={<LogOut size={16} color={COLORS.white} />}
        />
      </ScrollView>
    </SafeAreaView>
  );
}
