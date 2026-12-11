import { useEffect, useState } from 'react';
import { Save } from 'lucide-react';
import { adminApi } from '../api/client';
import { StatusBadge } from '../components/StatusBadge';

export function SettingsTrustTab() {
  const [radiusKm, setRadiusKm] = useState('5');
  const [expirySec, setExpirySec] = useState('300');
  const [feeInstant, setFeeInstant] = useState('29');
  const [feeDaily, setFeeDaily] = useState('49');
  const [feePro, setFeePro] = useState('99');
  const [complaints, setComplaints] = useState<any[]>([]);
  const [logs, setLogs] = useState<any[]>([]);
  const [msg, setMsg] = useState<string | null>(null);

  const load = async () => {
    const [settings, comps, audit] = await Promise.all([
      adminApi.getSettings(),
      adminApi.getComplaints(),
      adminApi.getAuditLogs(),
    ]);
    for (const s of settings) {
      if (s.key === 'matching_radius_km') setRadiusKm(String(s.value));
      if (s.key === 'request_expiry_seconds') setExpirySec(String(s.value));
      if (s.key === 'platform_fees' && typeof s.value === 'object') {
        setFeeInstant(String(s.value.INSTANT ?? 29));
        setFeeDaily(String(s.value.DAILY ?? 49));
        setFeePro(String(s.value.PRO ?? 99));
      }
    }
    setComplaints(comps);
    setLogs(audit);
  };

  useEffect(() => {
    load();
  }, []);

  const saveSettings = async (e: React.FormEvent) => {
    e.preventDefault();
    await adminApi.updateSettings({
      matching_radius_km: Number(radiusKm),
      request_expiry_seconds: Number(expirySec),
      platform_fees: {
        INSTANT: Number(feeInstant),
        DAILY: Number(feeDaily),
        PRO: Number(feePro),
      },
    });
    setMsg('Platform fees & matching rules updated.');
    load();
  };

  return (
    <div className="space-y-6">
      {msg && <div className="px-4 py-2 bg-[#EBF1EC] border border-[#C5DBC9] text-sage text-xs rounded-lg">{msg}</div>}

      <form onSubmit={saveSettings} className="bg-white border border-borderWarm rounded-xl p-5 space-y-4">
        <h3 className="text-sm font-bold text-espresso">Platform Fees &amp; Matching Engine Configuration</h3>
        <div className="grid grid-cols-1 md:grid-cols-5 gap-3 text-xs">
          <div>
            <label className="block text-taupe mb-1">Matching Radius (km)</label>
            <input type="number" step="0.5" value={radiusKm} onChange={(e) => setRadiusKm(e.target.value)} className="w-full px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
          </div>
          <div>
            <label className="block text-taupe mb-1">Request Expiry (sec)</label>
            <input type="number" value={expirySec} onChange={(e) => setExpirySec(e.target.value)} className="w-full px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
          </div>
          <div>
            <label className="block text-taupe mb-1">Instant Fee (INR)</label>
            <input type="number" value={feeInstant} onChange={(e) => setFeeInstant(e.target.value)} className="w-full px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
          </div>
          <div>
            <label className="block text-taupe mb-1">Daily Fee (INR)</label>
            <input type="number" value={feeDaily} onChange={(e) => setFeeDaily(e.target.value)} className="w-full px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
          </div>
          <div>
            <label className="block text-taupe mb-1">Pro Fee (INR)</label>
            <input type="number" value={feePro} onChange={(e) => setFeePro(e.target.value)} className="w-full px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
          </div>
        </div>
        <button type="submit" className="inline-flex items-center gap-1.5 px-4 py-2 bg-terracotta text-white text-xs font-semibold rounded-lg">
          <Save className="w-3.5 h-3.5" /> Save Configuration
        </button>
      </form>

      <div className="bg-white border border-borderWarm rounded-xl p-5">
        <h3 className="text-sm font-bold text-espresso mb-3">Complaints &amp; Disputes ({complaints.length})</h3>
        {complaints.length === 0 ? (
          <p className="text-xs text-taupe">No open customer/worker complaints.</p>
        ) : (
          <div className="space-y-3">
            {complaints.map((c) => (
              <div key={c.id} className="p-3 bg-alabaster border border-borderWarm rounded-lg flex items-center justify-between gap-3">
                <div>
                  <div className="flex items-center gap-2">
                    <span className="text-xs font-bold text-espresso">{c.subject}</span>
                    <StatusBadge status={c.status} />
                  </div>
                  <p className="text-xs text-taupe mt-1">{c.description}</p>
                </div>
                {c.status !== 'resolved' && (
                  <button
                    onClick={async () => {
                      await adminApi.patchComplaint(c.id, 'resolved', 'Resolved by operations desk.');
                      load();
                    }}
                    className="px-3 py-1.5 bg-sage text-white text-xs font-semibold rounded-lg"
                  >
                    Mark Resolved
                  </button>
                )}
              </div>
            ))}
          </div>
        )}
      </div>

      <div className="bg-white border border-borderWarm rounded-xl p-5">
        <h3 className="text-sm font-bold text-espresso mb-3">Recent Security Audit Trail</h3>
        <div className="max-h-72 overflow-y-auto divide-y divide-borderWarm text-xs">
          {logs.map((l) => (
            <div key={l.id} className="py-2 flex items-center justify-between gap-4">
              <div>
                <span className="font-mono font-semibold text-espresso">{l.action}</span>
                <span className="text-taupe ml-2">({l.resource_type})</span>
              </div>
              <span className="text-taupe tabular-nums">{new Date(l.created_at).toLocaleString()}</span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
