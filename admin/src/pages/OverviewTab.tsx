import { useEffect, useState } from 'react';
import {
  BarChart,
  Bar,
  XAxis,
  YAxis,
  Tooltip,
  ResponsiveContainer,
  PieChart,
  Pie,
  Cell,
} from 'recharts';
import { Users, Wrench, ShieldAlert, Activity, CheckCircle2, XCircle, IndianRupee, RefreshCw } from 'lucide-react';
import { adminApi } from '../api/client';

const MODE_COLORS: Record<string, string> = {
  INSTANT: '#D96B43',
  DAILY: '#4A6B53',
  PRO: '#5C4D42',
};

export function OverviewTab() {
  const [data, setData] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = async () => {
    setLoading(true);
    setError(null);
    try {
      setData(await adminApi.getAnalytics());
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    load();
  }, []);

  if (loading) {
    return <div className="p-8 text-sm text-taupe">Loading marketplace telemetry...</div>;
  }
  if (error || !data) {
    return (
      <div className="p-6 bg-white border border-borderWarm rounded-xl text-sm text-[#C84B31]">
        {error || 'Failed to load analytics'}
      </div>
    );
  }

  const kpis = data.kpis;
  const cards = [
    { label: 'Total Customers', value: kpis.total_customers, icon: Users, accent: 'text-espresso' },
    { label: 'Total Workers', value: kpis.total_workers, icon: Wrench, accent: 'text-umber' },
    { label: 'Pending KYC', value: kpis.pending_verifications, icon: ShieldAlert, accent: 'text-[#B86E18]' },
    { label: 'Active Bookings', value: kpis.active_bookings, icon: Activity, accent: 'text-terracotta' },
    { label: 'Completed Jobs', value: kpis.completed_bookings, icon: CheckCircle2, accent: 'text-sage' },
    { label: 'Cancelled', value: kpis.cancelled_bookings, icon: XCircle, accent: 'text-[#C84B31]' },
    { label: 'Platform Revenue', value: `₹${kpis.platform_revenue.toLocaleString('en-IN')}`, icon: IndianRupee, accent: 'text-terracotta' },
    { label: 'Gross Volume', value: `₹${kpis.gross_volume.toLocaleString('en-IN')}`, icon: IndianRupee, accent: 'text-espresso' },
  ];

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-lg font-bold text-espresso">Marketplace Analytics</h2>
          <p className="text-xs text-taupe">Live metrics aggregated from MySQL booking, verification, and payment ledgers</p>
        </div>
        <button
          onClick={load}
          className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium bg-white border border-borderWarm rounded-lg hover:bg-sand"
        >
          <RefreshCw className="w-3.5 h-3.5" /> Refresh
        </button>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {cards.map((c) => {
          const Icon = c.icon;
          return (
            <div key={c.label} className="bg-white border border-borderWarm rounded-xl p-4">
              <div className="flex items-center justify-between mb-2">
                <span className="text-xs font-medium text-taupe">{c.label}</span>
                <Icon className={`w-4 h-4 ${c.accent}`} />
              </div>
              <div className={`text-2xl font-bold tabular-nums ${c.accent}`}>{c.value}</div>
            </div>
          );
        })}
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="bg-white border border-borderWarm rounded-xl p-5">
          <h3 className="text-sm font-semibold text-espresso mb-4">Revenue &amp; Settlement Split (INR)</h3>
          <div className="h-64">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={data.revenue_breakdown}>
                <XAxis dataKey="component" tick={{ fontSize: 12, fill: '#787067' }} />
                <YAxis tick={{ fontSize: 12, fill: '#787067' }} />
                <Tooltip />
                <Bar dataKey="amount" fill="#D96B43" radius={[6, 6, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="bg-white border border-borderWarm rounded-xl p-5">
          <h3 className="text-sm font-semibold text-espresso mb-4">Bookings by Service Mode</h3>
          <div className="h-64 flex items-center justify-center">
            {data.bookings_by_mode.length === 0 ? (
              <p className="text-xs text-taupe">No bookings recorded yet.</p>
            ) : (
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie
                    data={data.bookings_by_mode}
                    dataKey="count"
                    nameKey="mode"
                    cx="50%"
                    cy="50%"
                    outerRadius={84}
                    label
                  >
                    {data.bookings_by_mode.map((entry: any) => (
                      <Cell key={entry.mode} fill={MODE_COLORS[entry.mode] || '#E5A93C'} />
                    ))}
                  </Pie>
                  <Tooltip />
                </PieChart>
              </ResponsiveContainer>
            )}
          </div>
        </div>
      </div>

      <div className="bg-white border border-borderWarm rounded-xl p-5">
        <h3 className="text-sm font-semibold text-espresso mb-3">Booking Status Distribution</h3>
        <div className="flex flex-wrap gap-3">
          {data.bookings_by_status.length === 0 && <span className="text-xs text-taupe">No bookings yet.</span>}
          {data.bookings_by_status.map((item: any) => (
            <div key={item.status} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg text-xs">
              <span className="text-taupe uppercase">{item.status.replace(/_/g, ' ')}: </span>
              <span className="font-bold text-espresso tabular-nums">{item.count}</span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
