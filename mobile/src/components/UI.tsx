import React from 'react';
import {
  ActivityIndicator,
  Text,
  TextInput,
  TextInputProps,
  TouchableOpacity,
  View,
} from 'react-native';
import { AlertCircle } from 'lucide-react-native';
import { COLORS } from '../theme/tokens';

export function Button({
  title,
  onPress,
  variant = 'primary',
  disabled = false,
  loading = false,
  icon,
}: {
  title: string;
  onPress: () => void;
  variant?: 'primary' | 'secondary' | 'outline' | 'danger';
  disabled?: boolean;
  loading?: boolean;
  icon?: React.ReactNode;
}) {
  const bg =
    variant === 'primary'
      ? COLORS.terracotta
      : variant === 'secondary'
      ? COLORS.sand
      : variant === 'danger'
      ? COLORS.error
      : COLORS.white;
  const txt =
    variant === 'primary' || variant === 'danger'
      ? COLORS.white
      : COLORS.espresso;
  const border = variant === 'outline' ? COLORS.borderWarm : 'transparent';

  return (
    <TouchableOpacity
      onPress={onPress}
      disabled={disabled || loading}
      activeOpacity={0.82}
      style={{
        backgroundColor: bg,
        borderColor: border,
        borderWidth: variant === 'outline' ? 1 : 0,
        borderRadius: 10,
        minHeight: 46,
        paddingVertical: 12,
        paddingHorizontal: 16,
        flexDirection: 'row',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 8,
        opacity: disabled || loading ? 0.55 : 1,
      }}
    >
      {loading ? (
        <ActivityIndicator size="small" color={txt} />
      ) : (
        <>
          {icon}
          <Text style={{ color: txt, fontSize: 14, fontWeight: '700' }}>{title}</Text>
        </>
      )}
    </TouchableOpacity>
  );
}

export function Card({
  children,
  style,
}: {
  children: React.ReactNode;
  style?: any;
}) {
  return (
    <View
      style={[
        {
          backgroundColor: COLORS.white,
          borderColor: COLORS.borderWarm,
          borderWidth: 1,
          borderRadius: 12,
          padding: 14,
        },
        style,
      ]}
    >
      {children}
    </View>
  );
}

export function Input({
  label,
  ...props
}: TextInputProps & { label?: string }) {
  return (
    <View style={{ gap: 6 }}>
      {label ? (
        <Text
          style={{
            fontSize: 11,
            fontWeight: '700',
            textTransform: 'uppercase',
            letterSpacing: 0.6,
            color: COLORS.taupe,
          }}
        >
          {label}
        </Text>
      ) : null}
      <TextInput
        placeholderTextColor={COLORS.taupe}
        {...props}
        style={[
          {
            backgroundColor: COLORS.alabaster,
            borderColor: COLORS.borderWarm,
            borderWidth: 1,
            borderRadius: 10,
            paddingHorizontal: 12,
            paddingVertical: 11,
            fontSize: 14,
            color: COLORS.espresso,
          },
          props.style,
        ]}
      />
    </View>
  );
}

export function StatusPill({ status }: { status: string }) {
  const s = status.toLowerCase();
  const isSuccess = ['verified', 'job_completed', 'paid', 'picked_up'].includes(s);
  const isError = ['cancelled', 'rejected', 'failed', 'expired', 'suspended'].includes(s);
  const bg = isSuccess ? COLORS.successBg : isError ? COLORS.errorBg : COLORS.instantBg;
  const fg = isSuccess ? COLORS.success : isError ? COLORS.error : COLORS.terracotta;
  return (
    <View
      style={{
        backgroundColor: bg,
        paddingHorizontal: 8,
        paddingVertical: 3,
        borderRadius: 6,
        alignSelf: 'flex-start',
      }}
    >
      <Text style={{ color: fg, fontSize: 10, fontWeight: '700', textTransform: 'uppercase' }}>
        {status.replace(/_/g, ' ')}
      </Text>
    </View>
  );
}

export function ErrorBanner({ message }: { message: string | null }) {
  if (!message) return null;
  return (
    <View
      style={{
        backgroundColor: COLORS.errorBg,
        borderColor: '#EFC2B8',
        borderWidth: 1,
        borderRadius: 10,
        padding: 10,
        flexDirection: 'row',
        alignItems: 'center',
        gap: 8,
      }}
    >
      <AlertCircle size={16} color={COLORS.error} />
      <Text style={{ color: COLORS.error, fontSize: 12, flex: 1 }}>{message}</Text>
    </View>
  );
}

export function LoadingState({ label = 'Loading...' }: { label?: string }) {
  return (
    <View style={{ padding: 28, alignItems: 'center', gap: 10 }}>
      <ActivityIndicator size="small" color={COLORS.terracotta} />
      <Text style={{ color: COLORS.taupe, fontSize: 13 }}>{label}</Text>
    </View>
  );
}

export function EmptyState({
  title,
  subtitle,
  icon,
}: {
  title: string;
  subtitle: string;
  icon?: React.ReactNode;
}) {
  return (
    <Card style={{ alignItems: 'center', paddingVertical: 28, gap: 8 }}>
      {icon}
      <Text style={{ color: COLORS.espresso, fontSize: 15, fontWeight: '700' }}>{title}</Text>
      <Text style={{ color: COLORS.taupe, fontSize: 12, textAlign: 'center', maxWidth: 260 }}>
        {subtitle}
      </Text>
    </Card>
  );
}
