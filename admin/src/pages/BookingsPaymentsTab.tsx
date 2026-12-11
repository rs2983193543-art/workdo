import { useEffect, useState } from 'react';
import { RefreshCw } from 'lucide-react';
import { adminApi } from '../api/client';
import { StatusBadge } from '../components/StatusBadge';

export function BookingsPaymentsTab() {
  const [subTab, setSubTab] = useState<'bookings' | 'payments'>('bookings');
  const [bookings, setBookings] = useState<any[]>([]);
  const [payments, setPayments] = useState<any[]>([]);
  const [statusFilter, setStatusFilter] = useState('');
  const [msg, setMsg] = useState<string | null>(null);

  const load = async () => {
    const [b, p] = await Promise.all([
      adminApi.getBookings(statusFilter || undefined),
      adminApi.getPayments(),
    ]);
    setBookings(b);
    setPayments(p);
  };

  useEffect(() => {
    load();
  }, [statusFilter]);

  const handleRetrySweep = async () => {
    const res = await adminApi.triggerMatchingRetry();
    setMsg(`Matching sweep complete: retried ${res.retried}, expired ${res.expired}`);
    load();
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="inline-flex bg-sand p-1 rounded-lg border border-borderWarm">
          <button
            onClick={() => setSubTab('bookings')}
            className={`px-3 py-1.5 text-xs font-semibold rounded-md ${
              subTab === 'bookings' ? 'bg-white text-espresso shadow-sm' : 'text-taupe'
            }`}
          >
            Bookings ({bookings.length})
          </button>
          <button
            onClick={() => setSubTab('payments')}
            className={`px-3 py-1.5 text-xs font-semibold rounded-md ${
              subTab === 'payments' ? 'bg-white text-espresso shadow-sm' : 'text-taupe'
            }`}
          >
            Split Payment Ledger ({payments.length})
          </button>
        </div>

        <div className="flex items-center gap-2">
          {subTab === 'bookings' && (
            <>
              <select
                value={statusFilter}
                onChange={(e) => setStatusFilter(e.target.value)}
                className="text-xs px-3 py-2 bg-white border border-borderWarm rounded-lg"
              >
                <option value="">All Statuses</option>
                <option value="matching">Matching</option>
                <option value="negotiating">Negotiating</option>
                <option value="material_pickup_pending">Material Pickup Pending</option>
                <option value="worker_on_the_way">Worker On The Way</option>
                <option value="job_started">Job Started</option>
                <option value="job_completed">Job Completed</option>
                <option value="cancelled">Cancelled</option>
              </select>
              <button
                onClick={handleRetrySweep}
                className="inline-flex items-center gap-1.5 px-3 py-2 text-xs font-semibold bg-white border border-borderWarm rounded-lg hover:bg-sand"
              >
                <RefreshCw className="w-3.5 h-3.5" /> Run Matching Retry
              </button>
            </>
          )}
        </div>
      </div>

      {msg && <div className="px-4 py-2 bg-[#EBF1EC] border border-[#C5DBC9] text-sage text-xs rounded-lg">{msg}</div>}

      {subTab === 'bookings' ? (
        <div className="bg-white border border-borderWarm rounded-xl overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-sand/60 border-b border-borderWarm text-taupe uppercase">
              <tr>
                <th className="py-3 px-4">Code</th>
                <th className="py-3 px-4">Service</th>
                <th className="py-3 px-4">Customer</th>
                <th className="py-3 px-4">Worker</th>
                <th className="py-3 px-4">Status</th>
                <th className="py-3 px-4">Breakdown (Mat / Fee / Lab)</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-borderWarm">
              {bookings.map((b) => (
                <tr key={b.id}>
                  <td className="py-3 px-4 font-mono font-semibold">{b.booking_code}</td>
                  <td className="py-3 px-4">{b.service_name} <span className="text-taupe">({b.category_mode})</span></td>
                  <td className="py-3 px-4">{b.customer_name}</td>
                  <td className="py-3 px-4">{b.worker_name || <span className="text-taupe italic">Unassigned</span>}</td>
                  <td className="py-3 px-4"><StatusBadge status={b.status} /></td>
                  <td className="py-3 px-4 tabular-nums">
                    ₹{b.material_total_amount} / ₹{b.platform_fee_amount} / ₹{b.agreed_labour_price || b.customer_proposed_labour_price}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : (
        <div className="bg-white border border-borderWarm rounded-xl overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-sand/60 border-b border-borderWarm text-taupe uppercase">
              <tr>
                <th className="py-3 px-4">Booking</th>
                <th className="py-3 px-4">Component</th>
                <th className="py-3 px-4">Method</th>
                <th className="py-3 px-4">Amount</th>
                <th className="py-3 px-4">Status</th>
                <th className="py-3 px-4">Idempotency Key</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-borderWarm">
              {payments.map((p) => (
                <tr key={p.id}>
                  <td className="py-3 px-4 font-mono">{p.booking_id.slice(0, 8)}...</td>
                  <td className="py-3 px-4 uppercase font-medium">{p.component.replace(/_/g, ' ')}</td>
                  <td className="py-3 px-4 uppercase">{p.payment_method}</td>
                  <td className="py-3 px-4 font-bold tabular-nums">₹{p.amount}</td>
                  <td className="py-3 px-4"><StatusBadge status={p.status} /></td>
                  <td className="py-3 px-4 font-mono text-taupe">{p.idempotency_key}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
