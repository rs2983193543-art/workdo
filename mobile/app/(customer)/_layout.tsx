import { Tabs, Redirect } from 'expo-router';
import { Home, Package, ClipboardList, User } from 'lucide-react-native';
import { useAuthStore } from '../../src/store/authStore';
import { useWebSocketEvents } from '../../src/hooks/useWebSocketEvents';
import { COLORS } from '../../src/theme/tokens';

export default function CustomerLayout() {
  const { accessToken, user } = useAuthStore();
  useWebSocketEvents();

  if (!accessToken || !user) {
    return <Redirect href="/(auth)/login" />;
  }
  if (user.role === 'worker') {
    return <Redirect href="/(worker)" />;
  }

  return (
    <Tabs
      screenOptions={{
        headerShown: false,
        tabBarActiveTintColor: COLORS.terracotta,
        tabBarInactiveTintColor: COLORS.taupe,
        tabBarStyle: {
          backgroundColor: COLORS.white,
          borderTopColor: COLORS.borderWarm,
          borderTopWidth: 1,
          height: 60,
          paddingBottom: 6,
          paddingTop: 6,
        },
        tabBarLabelStyle: {
          fontSize: 11,
          fontWeight: '600',
        },
      }}
    >
      <Tabs.Screen
        name="index"
        options={{
          title: 'Home',
          tabBarIcon: ({ color, size }) => <Home size={size} color={color} />,
        }}
      />
      <Tabs.Screen
        name="hardware"
        options={{
          title: 'Hardware Hub',
          tabBarIcon: ({ color, size }) => <Package size={size} color={color} />,
        }}
      />
      <Tabs.Screen
        name="bookings"
        options={{
          title: 'Bookings',
          tabBarIcon: ({ color, size }) => <ClipboardList size={size} color={color} />,
        }}
      />
      <Tabs.Screen
        name="profile"
        options={{
          title: 'Profile',
          tabBarIcon: ({ color, size }) => <User size={size} color={color} />,
        }}
      />
      <Tabs.Screen name="location" options={{ href: null }} />
      <Tabs.Screen name="book/[serviceId]" options={{ href: null }} />
      <Tabs.Screen name="booking/[id]" options={{ href: null }} />
    </Tabs>
  );
}
