import { Tabs, Redirect } from 'expo-router';
import { LayoutDashboard, Radio, IndianRupee, UserCheck } from 'lucide-react-native';
import { useAuthStore } from '../../src/store/authStore';
import { useWebSocketEvents } from '../../src/hooks/useWebSocketEvents';
import { COLORS } from '../../src/theme/tokens';

export default function WorkerLayout() {
  const { accessToken, user } = useAuthStore();
  useWebSocketEvents();

  if (!accessToken || !user) {
    return <Redirect href="/(auth)/login" />;
  }
  if (user.role === 'customer') {
    return <Redirect href="/(customer)" />;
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
          title: 'Dashboard',
          tabBarIcon: ({ color, size }) => <LayoutDashboard size={size} color={color} />,
        }}
      />
      <Tabs.Screen
        name="radar"
        options={{
          title: '5km Radar',
          tabBarIcon: ({ color, size }) => <Radio size={size} color={color} />,
        }}
      />
      <Tabs.Screen
        name="earnings"
        options={{
          title: 'Earnings',
          tabBarIcon: ({ color, size }) => <IndianRupee size={size} color={color} />,
        }}
      />
      <Tabs.Screen
        name="register"
        options={{
          title: 'KYC & Profile',
          tabBarIcon: ({ color, size }) => <UserCheck size={size} color={color} />,
        }}
      />
      <Tabs.Screen name="job/[id]" options={{ href: null }} />
    </Tabs>
  );
}
