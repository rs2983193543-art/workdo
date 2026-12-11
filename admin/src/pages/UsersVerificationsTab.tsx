import { useEffect, useState } from 'react';
import { Check, X, ExternalLink, UserCheck, UserX } from 'lucide-react';
import { adminApi } from '../api/client';
import { StatusBadge } from '../components/StatusBadge';

export function UsersVerificationsTab() {
  const [subTab, setSubTab] = useState<'verifications' | 'users'>('verifications');
  const [workers, setWorkers] = useState<any[]>([]);
  const [users, setUsers] = useState<any[]>([]);
  const [roleFilter, setRoleFilter] = useState('');
  const [rejectionReason, setRejectionReason] = useState('');
  const [rejectingId, setRejectingId] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [msg, setMsg] = useState<string | null>(null);

  const load = async () => {
    setLoading(true);
    try {
      const [w, u] = await Promise.all([
        adminApi.getWorkerVerifications(),
        adminApi.getUsers(roleFilter || undefined),
      ]);
      setWorkers(w);
      setUsers(u);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    load();
  }, [roleFilter]);

  const handleVerify = async (wpId: string, decision: string, reason?: string) => {
    await adminApi.verifyWorker(wpId, decision, reason);
    setMsg(`Worker verification updated to ${decision}`);
    setRejectingId(null);
    setRejectionReason('');
    load();
  };

  const toggleUser = async (userId: string, currentActive: boolean) => {
    await adminApi.patchUserStatus(userId, !currentActive);
    setMsg('User status updated');
    load();
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="inline-flex bg-sand p-1 rounded-lg border border-borderWarm">
          <button
            onClick={() => setSubTab('verifications')}
            className={`px-3 py-1.5 text-xs font-semibold rounded-md ${
              subTab === 'verifications' ? 'bg-white text-espresso shadow-sm' : 'text-taupe'
            }`}
          >
            Worker KYC Queue ({workers.length})
          </button>
          <button
            onClick={() => setSubTab('users')}
            className={`px-3 py-1.5 text-xs font-semibold rounded-md ${
              subTab === 'users' ? 'bg-white text-espresso shadow-sm' : 'text-taupe'
            }`}
          >
            All Users ({users.length})
          </button>
        </div>

        {subTab === 'users' && (
          <select
            value={roleFilter}
            onChange={(e) => setRoleFilter(e.target.value)}
            className="text-xs px-3 py-2 bg-white border border-borderWarm rounded-lg"
          >
            <option value="">All Roles</option>
            <option value="customer">Customers</option>
            <option value="worker">Workers</option>
            <option value="shop_staff">Shop Staff</option>
            <option value="admin">Admins</option>
          </select>
        )}
      </div>

      {msg && (
        <div className="px-4 py-2 bg-[#EBF1EC] border border-[#C5DBC9] text-sage text-xs font-medium rounded-lg">
          {msg}
        </div>
      )}

      {loading ? (
        <div className="text-sm text-taupe p-6">Loading directory...</div>
      ) : subTab === 'verifications' ? (
        <div className="space-y-4">
          {workers.map((w) => (
            <div key={w.worker_profile_id} className="bg-white border border-borderWarm rounded-xl p-5">
              <div className="flex flex-wrap items-start justify-between gap-4">
                <div>
                  <div className="flex items-center gap-2.5">
                    <h3 className="text-base font-bold text-espresso">{w.full_name}</h3>
                    <StatusBadge status={w.verification_status} />
                  </div>
                  <p className="text-xs text-taupe mt-1">
                    {w.phone} · {w.experience_years} yrs exp · {w.service_area} · UPI: {w.upi_id || 'N/A'}
                  </p>
                  <div className="flex flex-wrap gap-1.5 mt-2">
                    {w.skills.map((s: string) => (
                      <span key={s} className="px-2 py-0.5 text-[11px] bg-sand text-espresso rounded">
                        {s}
                      </span>
                    ))}
                  </div>
                </div>

                <div className="flex items-center gap-2">
                  {w.verification_status !== 'verified' && (
                    <button
                      onClick={() => handleVerify(w.worker_profile_id, 'verified')}
                      className="inline-flex items-center gap-1 px-3 py-1.5 bg-sage text-white text-xs font-semibold rounded-lg hover:opacity-90"
                    >
                      <Check className="w-3.5 h-3.5" /> Approve KYC
                    </button>
                  )}
                  <button
                    onClick={() => setRejectingId(w.worker_profile_id)}
                    className="inline-flex items-center gap-1 px-3 py-1.5 bg-[#FDF0ED] border border-[#EFC2B8] text-[#C84B31] text-xs font-semibold rounded-lg"
                  >
                    <X className="w-3.5 h-3.5" /> {w.verification_status === 'verified' ? 'Suspend' : 'Reject'}
                  </button>
                </div>
              </div>

              {w.documents.length > 0 && (
                <div className="mt-4 pt-3 border-t border-borderWarm flex flex-wrap gap-3">
                  {w.documents.map((d: any) => (
                    <a
                      key={d.id}
                      href={d.file_url.startsWith('http') ? d.file_url : `http://localhost:8000${d.file_url}`}
                      target="_blank"
                      rel="noreferrer"
                      className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-alabaster border border-borderWarm rounded-lg text-xs text-espresso hover:border-terracotta"
                    >
                      <span className="font-medium uppercase">{d.doc_type}</span>
                      {d.document_number_masked && <span className="text-taupe">({d.document_number_masked})</span>}
                      <ExternalLink className="w-3 h-3 text-taupe" />
                    </a>
                  ))}
                </div>
              )}

              {rejectingId === w.worker_profile_id && (
                <div className="mt-3 flex gap-2">
                  <input
                    type="text"
                    value={rejectionReason}
                    onChange={(e) => setRejectionReason(e.target.value)}
                    placeholder="Enter clear verification rejection/suspension reason..."
                    className="flex-1 px-3 py-1.5 text-xs bg-alabaster border border-borderWarm rounded-lg"
                  />
                  <button
                    onClick={() =>
                      handleVerify(
                        w.worker_profile_id,
                        w.verification_status === 'verified' ? 'suspended' : 'rejected',
                        rejectionReason || 'Document mismatch'
                      )
                    }
                    className="px-3 py-1.5 bg-[#C84B31] text-white text-xs font-semibold rounded-lg"
                  >
                    Confirm
                  </button>
                </div>
              )}
            </div>
          ))}
        </div>
      ) : (
        <div className="bg-white border border-borderWarm rounded-xl overflow-hidden">
          <table className="w-full text-left text-xs">
            <thead className="bg-sand/60 border-b border-borderWarm text-taupe uppercase">
              <tr>
                <th className="py-3 px-4">Name</th>
                <th className="py-3 px-4">Phone / Email</th>
                <th className="py-3 px-4">Role</th>
                <th className="py-3 px-4">Status</th>
                <th className="py-3 px-4 text-right">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-borderWarm">
              {users.map((u) => (
                <tr key={u.id}>
                  <td className="py-3 px-4 font-semibold text-espresso">{u.full_name}</td>
                  <td className="py-3 px-4 text-taupe">{u.phone} {u.email ? `· ${u.email}` : ''}</td>
                  <td className="py-3 px-4 uppercase font-medium">{u.role}</td>
                  <td className="py-3 px-4">
                    <StatusBadge status={u.is_active ? 'verified' : 'suspended'} />
                  </td>
                  <td className="py-3 px-4 text-right">
                    <button
                      onClick={() => toggleUser(u.id, u.is_active)}
                      className="inline-flex items-center gap-1 px-2.5 py-1 border border-borderWarm rounded-md hover:bg-sand"
                    >
                      {u.is_active ? <UserX className="w-3.5 h-3.5 text-[#C84B31]" /> : <UserCheck className="w-3.5 h-3.5 text-sage" />}
                      {u.is_active ? 'Deactivate' : 'Activate'}
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
