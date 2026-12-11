import React, { useState } from 'react';
import { Pressable, ScrollView, Text, TextInput, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useQuery } from '@tanstack/react-query';
import { Minus, Package, Plus, Search, ShoppingBag } from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { Card, EmptyState, LoadingState } from '../../src/components/UI';
import { useLocationCartStore } from '../../src/store/locationCartStore';
import { COLORS } from '../../src/theme/tokens';

const CATEGORIES = [
  { key: '', label: 'All' },
  { key: 'taps', label: 'Taps' },
  { key: 'pipes', label: 'Pipes' },
  { key: 'electrical_wires', label: 'Wires' },
  { key: 'switches', label: 'Switches' },
  { key: 'sockets', label: 'Sockets' },
  { key: 'connectors', label: 'Connectors' },
  { key: 'plumbing_accessories', label: 'Plumbing' },
  { key: 'other_repair_materials', label: 'Other' },
];

export default function HardwareHubScreen() {
  const [category, setCategory] = useState('');
  const [search, setSearch] = useState('');
  const { cart, addToCart, updateQty, clearCart } = useLocationCartStore();

  const productsQuery = useQuery({
    queryKey: ['hardwareProducts', category, search],
    queryFn: () =>
      workdoApi.getHardwareProducts({
        category: category || undefined,
        search: search.trim() || undefined,
      }),
  });

  const cartTotal = cart.reduce((sum, i) => sum + i.product.selling_price * i.quantity, 0);
  const cartCount = cart.reduce((sum, i) => sum + i.quantity, 0);

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView contentContainerStyle={{ padding: 16, gap: 14, paddingBottom: 32 }}>
        <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
          <View>
            <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>Hardware Hub</Text>
            <Text style={{ fontSize: 12, color: COLORS.taupe }}>
              Genuine spares · Picked up &amp; verified before job start
            </Text>
          </View>
          {cartCount > 0 ? (
            <Pressable
              onPress={clearCart}
              style={{
                backgroundColor: COLORS.instantBg,
                paddingHorizontal: 10,
                paddingVertical: 6,
                borderRadius: 8,
              }}
            >
              <Text style={{ fontSize: 11, fontWeight: '700', color: COLORS.terracotta }}>
                Clear ({cartCount})
              </Text>
            </Pressable>
          ) : null}
        </View>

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
            placeholder="Search taps, CPVC pipes, Havells wire..."
            placeholderTextColor={COLORS.taupe}
            style={{ flex: 1, paddingVertical: 10, fontSize: 14, color: COLORS.espresso }}
          />
        </View>

        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ gap: 8 }}>
          {CATEGORIES.map((c) => {
            const active = category === c.key;
            return (
              <Pressable
                key={c.key || 'all'}
                onPress={() => setCategory(c.key)}
                style={{
                  paddingHorizontal: 12,
                  paddingVertical: 7,
                  borderRadius: 8,
                  backgroundColor: active ? COLORS.terracotta : COLORS.white,
                  borderWidth: 1,
                  borderColor: active ? COLORS.terracotta : COLORS.borderWarm,
                }}
              >
                <Text style={{ fontSize: 12, fontWeight: '700', color: active ? COLORS.white : COLORS.espresso }}>
                  {c.label}
                </Text>
              </Pressable>
            );
          })}
        </ScrollView>

        {cartCount > 0 ? (
          <Card style={{ backgroundColor: COLORS.sand, flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}>
              <ShoppingBag size={18} color={COLORS.terracotta} />
              <View>
                <Text style={{ fontSize: 13, fontWeight: '700', color: COLORS.espresso }}>
                  {cartCount} spare part(s) queued for next booking
                </Text>
                <Text style={{ fontSize: 12, color: COLORS.taupe }}>Total: ₹{cartTotal.toFixed(2)}</Text>
              </View>
            </View>
          </Card>
        ) : null}

        {productsQuery.isLoading ? (
          <LoadingState label="Loading Hardware Hub catalog..." />
        ) : (productsQuery.data || []).length === 0 ? (
          <EmptyState
            title="No matching hardware items"
            subtitle="Try clearing filters or searching another spare part."
            icon={<Package size={24} color={COLORS.taupe} />}
          />
        ) : (
          (productsQuery.data || []).map((prod) => {
            const inCart = cart.find((i) => i.product.id === prod.id);
            const qty = inCart?.quantity || 0;
            return (
              <Card key={prod.id} style={{ gap: 8 }}>
                <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'flex-start' }}>
                  <View style={{ flex: 1, paddingRight: 10 }}>
                    <Text style={{ fontSize: 11, color: COLORS.taupe, fontWeight: '600' }}>
                      {prod.sku} · {prod.category.replace(/_/g, ' ').toUpperCase()}
                    </Text>
                    <Text style={{ fontSize: 15, fontWeight: '700', color: COLORS.espresso, marginTop: 2 }}>
                      {prod.name}
                    </Text>
                  </View>
                  <Text style={{ fontSize: 16, fontWeight: '800', color: COLORS.espresso }}>
                    ₹{prod.selling_price}
                  </Text>
                </View>

                <Text style={{ fontSize: 12, color: COLORS.taupe }}>{prod.description}</Text>

                <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginTop: 4 }}>
                  <Text style={{ fontSize: 11, fontWeight: '700', color: prod.available_stock > 0 ? COLORS.success : COLORS.error }}>
                    {prod.available_stock > 0 ? `${prod.available_stock} ${prod.unit} in stock` : 'Out of Stock'}
                  </Text>

                  {qty === 0 ? (
                    <Pressable
                      disabled={prod.available_stock <= 0}
                      onPress={() => addToCart(prod)}
                      style={{
                        backgroundColor: prod.available_stock > 0 ? COLORS.terracotta : COLORS.borderWarm,
                        paddingHorizontal: 14,
                        paddingVertical: 7,
                        borderRadius: 8,
                      }}
                    >
                      <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.white }}>Add to Booking</Text>
                    </Pressable>
                  ) : (
                    <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}>
                      <Pressable
                        onPress={() => updateQty(prod.id, qty - 1)}
                        style={{ padding: 6, backgroundColor: COLORS.sand, borderRadius: 6 }}
                      >
                        <Minus size={14} color={COLORS.espresso} />
                      </Pressable>
                      <Text style={{ fontSize: 14, fontWeight: '700', color: COLORS.espresso }}>{qty}</Text>
                      <Pressable
                        onPress={() => updateQty(prod.id, qty + 1)}
                        style={{ padding: 6, backgroundColor: COLORS.terracotta, borderRadius: 6 }}
                      >
                        <Plus size={14} color={COLORS.white} />
                      </Pressable>
                    </View>
                  )}
                </View>
              </Card>
            );
          })
        )}
      </ScrollView>
    </SafeAreaView>
  );
}
