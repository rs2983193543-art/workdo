import { Redirect } from 'expo-router';
import { View } from 'react-native';
import { LoadingState } from '../src/components/UI';
import { useAuthStore } from '../src/store/authStore';
import { COLORS } from '../src/theme/tokens';

export default function IndexGate() {
  const { hydrated, accessToken, user } = useAuthStore();

  if (!hydrated) {
    return (
      <View style={{ flex: 1, backgroundColor: COLORS.alabaster, justifyContent: 'center' }}>
        <LoadingState label="Initializing WORKDO..." />
      </View>
    );
  }

  if (!accessToken || !user) {
    return <Redirect href="/(auth)/login" />;
  }

  if (user.role === 'worker') {
    return <Redirect href="/(worker)" />;
  }

  return <Redirect href="/(customer)" />;
}
