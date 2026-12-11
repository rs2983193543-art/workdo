import React, { useState } from 'react';
import { Pressable, RefreshControl, ScrollView, Text, TextInput, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { useQuery } from '@tanstack/react-query';
import {
  ArrowRight,
  ChevronRight,
  Heart,
  MapPin,
  Package,
  Search,
  Star,
  Wrench,
  Zap,
} from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { Card, EmptyState, LoadingState, StatusPill } from '../../src/components/UI';
import { useAuthStore } from '../../src/store/authStore';
import { useLocationCartStore } from '../../src/store/locationCartStore';
import { COLORS, MODE_BADGE } from '../../src/theme/tokens';

export default function CustomerHomeScreen() {
  const router = useRouter();
  const user = useAuthStore((s) => s.user);
  const location = useLocationCartStore((s) => s.location);
  const cartCount = useLocationCartStore((s) => s.cart.reduce((acc, i) => acc + i.quantity, 0));

  const [selectedCategory, setSelectedCategory] = useState<string>('');
  const [search, setSearch] = useState('');

  const categoriesQuery = useQuery({
    queryKey: ['categories'],
    queryFn: workdoApi.getCategories,
  });

  const servicesQuery = useQuery({
    queryKey: ['services', selectedCategory, search],
    queryFn: () =>
      workdoApi.getServices({
        category_slug: selectedCategory || undefined,
        search: search.trim() || undefined,
      }),
  });

  const nearbyQuery = useQuery({
    queryKey: ['nearbyWorkers', location.latitude, location.longitude, selectedCategory],
    queryFn: () =>
      workdoApi.getNearbyWorkers(
        location.latitude,
        location.longitude,
        5,
        selectedCategory || undefined
      ),
  });

  const bookingsQuery = useQuery({
    queryKey: ['bookings'],
    queryFn: () => workdoApi.getBookings(),
  });

  const favouritesQuery = useQuery({
    queryKey: ['favourites'],
    queryFn: workdoApi.getFavourites,
  });

  const activeBooking = bookingsQuery.data?.find((b) =>
    [
      'matching',
      'negotiating',
      'worker_assigned',
      'material_pickup_pending',
      'worker_on_the_way',
      'arrived',
      'job_started',
    ].includes(b.status)
  );

  const favIds = new Set((favouritesQuery.data || []).map((f: any) => f.worker_user_id));

  const onRefresh = () => {
    categoriesQuery.refetch();
    servicesQuery.refetch();
    nearbyQuery.refetch();
    bookingsQuery.refetch();
  };

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView
        contentContainerStyle={{ padding: 16, gap: 16, paddingBottom: 32 }}
        refreshControl={
          <RefreshControl
            refreshing={servicesQuery.isRefetching}
            onRefresh={onRefresh}
            tintColor={COLORS.terracotta}
          />
        }
      >
        {/* Top Greeting & Location Header */}
        <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
          <View style={{ flex: 1 }}>
            <Text style={{ fontSize: 12, color: COLORS.taupe, fontWeight: '600' }}>
              Welcome back
            </Text>
            <Text style={{ fontSize: 21, fontWeight: '800', color: COLORS.espresso }}>
              {user?.full_name || 'Customer'}
            </Text>
          </View>
          <Pressable
            onPress={() => router.push('/(customer)/location')}
            style={{
              flexDirection: 'row',
              alignItems: 'center',
              gap: 6,
              backgroundColor: COLORS.white,
              borderColor: COLORS.borderWarm,
              borderWidth: 1,
              paddingHorizontal: 10,
              paddingVertical: 7,
              borderRadius: 10,
              maxWidth: '52%',
            }}
          >
            <MapPin size={14} color={COLORS.terracotta} />
            <Text numberOfLines={1} style={{ fontSize: 12, fontWeight: '600', color: COLORS.espresso }}>
              {location.addressLabel}
            </Text>
          </Pressable>
        </View>

        {/* Search Input */}
        <View
          style={{
            flexDirection: 'row',
            alignItems: 'center',
            gap: 8,
            backgroundColor: COLORS.white,
            borderColor: COLORS.borderWarm,
            borderWidth: 1,
            borderRadius: 10,
            paddingHorizontal: 12,
          }}
        >
          <Search size={16} color={COLORS.taupe} />
          <TextInput
            value={search}
            onChangeText={setSearch}
            placeholder="Search plumber, electrician, maid, AC repair..."
            placeholderTextColor={COLORS.taupe}
            style={{ flex: 1, paddingVertical: 11, fontSize: 14, color: COLORS.espresso }}
          />
        </View>

        {/* Active Booking Banner */}
        {activeBooking ? (
          <Pressable onPress={() => router.push(`/(customer)/booking/${activeBooking.id}`)}>
            <Card style={{ backgroundColor: COLORS.sand, gap: 8 }}>
              <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.taupe }}>
                  ACTIVE BOOKING · {activeBooking.booking_code}
                </Text>
                <StatusPill status={activeBooking.status} />
              </View>
              <Text style={{ fontSize: 15, fontWeight: '800', color: COLORS.espresso }}>
                {activeBooking.service_name}
              </Text>
              <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                  {activeBooking.worker_name
                    ? `Partner: ${activeBooking.worker_name}`
                    : 'Finding nearby verified partner'}
                </Text>
                <View style={{ flexDirection: 'row', alignItems: 'center', gap: 4 }}>
                  <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>Track / Manage</Text>
                  <ArrowRight size={14} color={COLORS.terracotta} />
                </View>
              </View>
            </Card>
          </Pressable>
        ) : null}

        {/* Category Filter Tabs (Instant / Daily / Pro) */}
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ gap: 8 }}>
          <Pressable
            onPress={() => setSelectedCategory('')}
            style={{
              paddingHorizontal: 14,
              paddingVertical: 8,
              borderRadius: 8,
              backgroundColor: selectedCategory === '' ? COLORS.espresso : COLORS.white,
              borderWidth: 1,
              borderColor: selectedCategory === '' ? COLORS.espresso : COLORS.borderWarm,
            }}
          >
            <Text style={{ fontSize: 12, fontWeight: '700', color: selectedCategory === '' ? COLORS.white : COLORS.espresso }}>
              All Services
            </Text>
          </Pressable>
          {(categoriesQuery.data || []).map((cat) => {
            const active = selectedCategory === cat.slug;
            return (
              <Pressable
                key={cat.id}
                onPress={() => setSelectedCategory(active ? '' : cat.slug)}
                style={{
                  paddingHorizontal: 14,
                  paddingVertical: 8,
                  borderRadius: 8,
                  backgroundColor: active ? COLORS.terracotta : COLORS.white,
                  borderWidth: 1,
                  borderColor: active ? COLORS.terracotta : COLORS.borderWarm,
                }}
              >
                <Text style={{ fontSize: 12, fontWeight: '700', color: active ? COLORS.white : COLORS.espresso }}>
                  {cat.name}
                </Text>
              </Pressable>
            );
          })}
        </ScrollView>

        {/* Hardware Hub Shortcut */}
        <Pressable onPress={() => router.push('/(customer)/hardware')}>
          <Card style={{ flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12, flex: 1 }}>
              <View
                style={{
                  width: 40,
                  height: 40,
                  borderRadius: 10,
                  backgroundColor: COLORS.instantBg,
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                <Package size={18} color={COLORS.terracotta} />
              </View>
              <View style={{ flex: 1 }}>
                <Text style={{ fontSize: 14, fontWeight: '700', color: COLORS.espresso }}>
                  WORKDO Hardware Hub
                </Text>
                <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                  Order genuine taps, pipes, wires &amp; switches picked up by your worker
                  {cartCount > 0 ? ` · ${cartCount} in cart` : ''}
                </Text>
              </View>
            </View>
            <ChevronRight size={18} color={COLORS.taupe} />
          </Card>
        </Pressable>

        {/* Services List */}
        <View style={{ gap: 10 }}>
          <Text style={{ fontSize: 16, fontWeight: '800', color: COLORS.espresso }}>
            {selectedCategory ? `${selectedCategory.toUpperCase()} Services` : 'Popular Home Services'}
          </Text>
          {servicesQuery.isLoading ? (
            <LoadingState label="Loading services..." />
          ) : (servicesQuery.data || []).length === 0 ? (
            <EmptyState
              title="No matching services"
              subtitle="Try a different search keyword or category filter."
              icon={<Wrench size={24} color={COLORS.taupe} />}
            />
          ) : (
            (servicesQuery.data || []).map((svc) => {
              const badge = MODE_BADGE[svc.category_mode] || MODE_BADGE.INSTANT;
              return (
                <Pressable
                  key={svc.id}
                  onPress={() => router.push(`/(customer)/book/${svc.id}`)}
                >
                  <Card style={{ gap: 8 }}>
                    <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                      <View style={{ backgroundColor: badge.bg, paddingHorizontal: 8, paddingVertical: 3, borderRadius: 6 }}>
                        <Text style={{ fontSize: 10, fontWeight: '700', color: badge.text }}>
                          {badge.label.toUpperCase()}
                        </Text>
                      </View>
                      <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.espresso }}>
                        ₹{svc.base_price_min} – ₹{svc.base_price_max}
                      </Text>
                    </View>
                    <Text style={{ fontSize: 15, fontWeight: '700', color: COLORS.espresso }}>{svc.name}</Text>
                    <Text style={{ fontSize: 12, color: COLORS.taupe }}>{svc.description}</Text>
                    <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginTop: 2 }}>
                      <Text style={{ fontSize: 11, color: COLORS.taupe }}>
                        Est. {svc.estimated_duration_mins} mins · Platform fee ₹{svc.platform_fee}
                      </Text>
                      <View style={{ flexDirection: 'row', alignItems: 'center', gap: 4 }}>
                        <Zap size={13} color={COLORS.terracotta} />
                        <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.terracotta }}>Book &amp; Bid</Text>
                      </View>
                    </View>
                  </Card>
                </Pressable>
              );
            })
          )}
        </View>

        {/* Nearby Verified Professionals */}
        <View style={{ gap: 10 }}>
          <Text style={{ fontSize: 16, fontWeight: '800', color: COLORS.espresso }}>
            Verified Partners Within 5 km
          </Text>
          {nearbyQuery.isLoading ? (
            <LoadingState label="Scanning 5 km zone..." />
          ) : (nearbyQuery.data || []).length === 0 ? (
            <EmptyState
              title="No online workers in this 5 km zone right now"
              subtitle="Create a booking anyway—our retry radar expands automatically and notifies partners."
            />
          ) : (
            (nearbyQuery.data || []).map((w: any) => {
              const isFav = favIds.has(w.worker_user_id);
              return (
                <Card key={w.worker_profile_id} style={{ gap: 6 }}>
                  <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                    <View>
                      <Text style={{ fontSize: 14, fontWeight: '700', color: COLORS.espresso }}>{w.full_name}</Text>
                      <Text style={{ fontSize: 12, color: COLORS.taupe }}>
                        {w.service_area} · {w.distance_km} km away (~{w.eta_minutes} min)
                      </Text>
                    </View>
                    <Pressable
                      onPress={async () => {
                        await workdoApi.toggleFavourite(w.worker_user_id, isFav);
                        favouritesQuery.refetch();
                      }}
                    >
                      <Heart
                        size={18}
                        color={isFav ? COLORS.terracotta : COLORS.taupe}
                        fill={isFav ? COLORS.terracotta : 'none'}
                      />
                    </Pressable>
                  </View>
                  <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}>
                    <View style={{ flexDirection: 'row', alignItems: 'center', gap: 4 }}>
                      <Star size={13} color={COLORS.ochre} fill={COLORS.ochre} />
                      <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.espresso }}>{w.rating_avg}</Text>
                    </View>
                    <Text style={{ fontSize: 11, color: COLORS.taupe }}>
                      {w.total_completed_jobs} jobs · {w.experience_years} yrs exp
                    </Text>
                  </View>
                  <Text style={{ fontSize: 11, color: COLORS.sage, fontWeight: '600' }}>
                    {w.skills.join(' · ')}
                  </Text>
                </Card>
              );
            })
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
