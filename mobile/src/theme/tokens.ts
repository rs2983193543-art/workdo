export const COLORS = {
  alabaster: '#FAF7F2',
  sand: '#F2ECE1',
  white: '#FFFFFF',
  borderWarm: '#E6DFD3',
  terracotta: '#D96B43',
  terracottaHover: '#C25932',
  ochre: '#E5A93C',
  espresso: '#231F1E',
  taupe: '#787067',
  sage: '#4A6B53',
  success: '#3F7D58',
  successBg: '#EBF1EC',
  warning: '#D98A2B',
  warningBg: '#FFF5E8',
  error: '#C84B31',
  errorBg: '#FDF0ED',
  instantBg: '#FCEEE8',
  instantText: '#D96B43',
  dailyBg: '#EBF1EC',
  dailyText: '#4A6B53',
  proBg: '#EFECE6',
  proText: '#5C4D42',
} as const;

export const SPACING = {
  xs: 4,
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24,
  xxl: 32,
} as const;

export const MODE_BADGE: Record<string, { bg: string; text: string; label: string }> = {
  INSTANT: { bg: COLORS.instantBg, text: COLORS.instantText, label: 'Instant' },
  DAILY: { bg: COLORS.dailyBg, text: COLORS.dailyText, label: 'Daily' },
  PRO: { bg: COLORS.proBg, text: COLORS.proText, label: 'Pro' },
};
