import '../global.css';
import { useEffect } from 'react';
import { Text, TouchableOpacity, View } from 'react-native';
import { Stack } from 'expo-router';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { useAuthStore } from '../src/store/authStore';
import { COLORS } from '../src/theme/tokens';

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      retry: 1,
      staleTime: 10_000,
    },
  },
});

export function ErrorBoundary({ error, retry }: { error: Error; retry: () => void }) {
  return (
    <View
      style={{
        flex: 1,
        backgroundColor: COLORS.alabaster,
        padding: 24,
        justifyContent: 'center',
        gap: 12,
      }}
    >
      <Text style={{ fontSize: 18, fontWeight: '800', color: COLORS.espresso }}>
        WORKDO Screen Error
      </Text>
      <Text style={{ fontSize: 13, color: COLORS.error }}>{error.message}</Text>
      <TouchableOpacity
        onPress={retry}
        style={{
          backgroundColor: COLORS.terracotta,
          paddingVertical: 12,
          paddingHorizontal: 16,
          borderRadius: 10,
          alignItems: 'center',
        }}
      >
        <Text style={{ color: COLORS.white, fontWeight: '700' }}>Reload Screen</Text>
      </TouchableOpacity>
    </View>
  );
}

export default function RootLayout() {
  const hydrate = useAuthStore((s) => s.hydrate);

  useEffect(() => {
    hydrate();
  }, [hydrate]);

  return (
    <SafeAreaProvider>
      <QueryClientProvider client={queryClient}>
        <StatusBar style="dark" />
        <Stack
          screenOptions={{
            headerShown: false,
            contentStyle: { backgroundColor: COLORS.alabaster },
          }}
        />
      </QueryClientProvider>
    </SafeAreaProvider>
  );
}
