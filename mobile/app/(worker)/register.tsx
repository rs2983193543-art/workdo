import React, { useState } from 'react';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import * as ImagePicker from 'expo-image-picker';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { LogOut, Upload } from 'lucide-react-native';
import { workdoApi } from '../../src/api/services';
import { Button, Card, ErrorBanner, Input, StatusPill } from '../../src/components/UI';
import { useAuthStore } from '../../src/store/authStore';
import { COLORS } from '../../src/theme/tokens';

export default function WorkerRegisterKycScreen() {
  const router = useRouter();
  const queryClient = useQueryClient();
  const { user, logout, refreshUser } = useAuthStore();

  const [fullName, setFullName] = useState(user?.full_name || '');
  const [experienceYears, setExperienceYears] = useState('3');
  const [serviceArea, setServiceArea] = useState('City Center & Thatipur, Gwalior');
  const [homeAddress, setHomeAddress] = useState('');
  const [upiId, setUpiId] = useState('');
  const [selectedServiceIds, setSelectedServiceIds] = useState<string[]>([]);
  const [aadhaarMasked, setAadhaarMasked] = useState('XXXX-XXXX-');
  const [saving, setSaving] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const servicesQuery = useQuery({
    queryKey: ['allServicesForWorker'],
    queryFn: () => workdoApi.getServices(),
  });

  const dashQuery = useQuery({
    queryKey: ['workerDashboard'],
    queryFn: workdoApi.getWorkerDashboard,
  });

  const toggleSkill = (id: string) => {
    setSelectedServiceIds((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]
    );
  };

  const handleSaveRegistration = async () => {
    if (!fullName.trim() || selectedServiceIds.length === 0) {
      setError('Enter your name and select at least one service skill.');
      return;
    }
    setError(null);
    setSaving(true);
    try {
      await workdoApi.registerWorker({
        full_name: fullName.trim(),
        experience_years: Number(experienceYears) || 1,
        service_area: serviceArea.trim(),
        home_address: homeAddress.trim() || undefined,
        service_radius_km: 5,
        service_ids: selectedServiceIds,
        upi_id: upiId.trim() || undefined,
      });
      await refreshUser();
      queryClient.invalidateQueries({ queryKey: ['workerDashboard'] });
      setNotice('Worker registration & skills saved. Upload KYC documents below.');
    } catch (err: any) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  };

  const uploadKycDoc = async (docType: string) => {
    setError(null);
    const res = await ImagePicker.launchImageLibraryAsync({
      mediaTypes: ['images'],
      quality: 0.8,
    });
    if (!res.canceled && res.assets[0]?.uri) {
      try {
        await workdoApi.uploadWorkerDocument(docType, aadhaarMasked, res.assets[0].uri);
        setNotice(`${docType.toUpperCase()} uploaded for Admin verification.`);
        dashQuery.refetch();
      } catch (err: any) {
        setError(err.message);
      }
    }
  };

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: COLORS.alabaster }}>
      <ScrollView contentContainerStyle={{ padding: 16, gap: 14, paddingBottom: 40 }}>
        <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
          <Text style={{ fontSize: 20, fontWeight: '800', color: COLORS.espresso }}>Partner KYC &amp; Skills</Text>
          {dashQuery.data?.worker_profile?.verification_status ? (
            <StatusPill status={dashQuery.data.worker_profile.verification_status} />
          ) : null}
        </View>

        {notice ? (
          <Card style={{ backgroundColor: COLORS.successBg, borderColor: '#C5DBC9' }}>
            <Text style={{ fontSize: 12, color: COLORS.success, fontWeight: '700' }}>{notice}</Text>
          </Card>
        ) : null}
        <ErrorBanner message={error} />

        <Card style={{ gap: 12 }}>
          <Input label="Full Name" value={fullName} onChangeText={setFullName} />
          <Input label="Experience (Years)" value={experienceYears} onChangeText={setExperienceYears} keyboardType="number-pad" />
          <Input label="Primary Service Area" value={serviceArea} onChangeText={setServiceArea} />
          <Input label="Home / Base Address" value={homeAddress} onChangeText={setHomeAddress} />
          <Input label="Direct UPI ID (for labour payouts)" value={upiId} onChangeText={setUpiId} placeholder="name@okicici" />

          <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.taupe }}>SELECT SKILLS</Text>
          <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 8 }}>
            {(servicesQuery.data || []).map((svc) => {
              const selected = selectedServiceIds.includes(svc.id);
              return (
                <Pressable
                  key={svc.id}
                  onPress={() => toggleSkill(svc.id)}
                  style={{
                    paddingHorizontal: 10,
                    paddingVertical: 7,
                    borderRadius: 8,
                    borderWidth: 1,
                    borderColor: selected ? COLORS.terracotta : COLORS.borderWarm,
                    backgroundColor: selected ? COLORS.instantBg : COLORS.alabaster,
                  }}
                >
                  <Text style={{ fontSize: 11, fontWeight: '700', color: selected ? COLORS.terracotta : COLORS.espresso }}>
                    {svc.name}
                  </Text>
                </Pressable>
              );
            })}
          </View>

          <Button title="Save Partner Profile & Skills" onPress={handleSaveRegistration} loading={saving} />
        </Card>

        <Card style={{ gap: 10 }}>
          <Text style={{ fontSize: 14, fontWeight: '800', color: COLORS.espresso }}>Identity &amp; Verification Documents</Text>
          <Input label="Masked ID Number (Last 4 digits)" value={aadhaarMasked} onChangeText={setAadhaarMasked} />
          <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 8 }}>
            {(['aadhaar', 'pan', 'skill_certificate', 'selfie'] as const).map((docType) => (
              <Button
                key={docType}
                title={`Upload ${docType.replace('_', ' ').toUpperCase()}`}
                variant="outline"
                onPress={() => uploadKycDoc(docType)}
                icon={<Upload size={14} color={COLORS.terracotta} />}
              />
            ))}
          </View>
          {(dashQuery.data?.documents || []).map((doc: any) => (
            <View key={doc.id} style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', paddingTop: 6 }}>
              <Text style={{ fontSize: 12, fontWeight: '700', color: COLORS.espresso }}>{doc.doc_type.toUpperCase()}</Text>
              <StatusPill status={doc.verification_status} />
            </View>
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
