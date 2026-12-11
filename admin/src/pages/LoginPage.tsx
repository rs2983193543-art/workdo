import { useState } from 'react';
import { Lock, Mail, ShieldCheck, AlertCircle } from 'lucide-react';
import { adminApi, AdminSessionUser } from '../api/client';

interface LoginPageProps {
  onSuccess: (user: AdminSessionUser) => void;
}

export function LoginPage({ onSuccess }: LoginPageProps) {
  const [email, setEmail] = useState('admin@workdo.in');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setLoading(true);
    try {
      const user = await adminApi.login(email.trim(), password);
      onSuccess(user);
    } catch (err: any) {
      setError(err.message || 'Authentication failed');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-alabaster flex items-center justify-center p-6">
      <div className="w-full max-w-md bg-white border border-borderWarm rounded-xl p-8">
        <div className="flex items-center gap-3 mb-6">
          <div className="w-10 h-10 rounded-lg bg-terracotta/10 border border-terracotta/25 flex items-center justify-center">
            <ShieldCheck className="w-5 h-5 text-terracotta" />
          </div>
          <div>
            <h1 className="text-xl font-bold tracking-tight text-espresso">WORKDO Console</h1>
            <p className="text-xs text-taupe">Operations, Verification &amp; Hardware Hub Desk</p>
          </div>
        </div>

        {error && (
          <div className="mb-4 flex items-center gap-2 rounded-lg border border-[#EFC2B8] bg-[#FDF0ED] px-3 py-2.5 text-sm text-[#C84B31]">
            <AlertCircle className="w-4 h-4 shrink-0" />
            <span>{error}</span>
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="block text-xs font-semibold uppercase tracking-wider text-taupe mb-1.5">
              Staff / Admin Email
            </label>
            <div className="relative">
              <Mail className="w-4 h-4 text-taupe absolute left-3 top-1/2 -translate-y-1/2" />
              <input
                type="email"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="admin@workdo.in"
                className="w-full pl-9 pr-3 py-2.5 text-sm bg-alabaster border border-borderWarm rounded-lg focus:outline-none focus:border-terracotta"
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-semibold uppercase tracking-wider text-taupe mb-1.5">
              Password
            </label>
            <div className="relative">
              <Lock className="w-4 h-4 text-taupe absolute left-3 top-1/2 -translate-y-1/2" />
              <input
                type="password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="Enter password"
                className="w-full pl-9 pr-3 py-2.5 text-sm bg-alabaster border border-borderWarm rounded-lg focus:outline-none focus:border-terracotta"
              />
            </div>
          </div>

          <button
            type="submit"
            disabled={loading}
            className="w-full py-2.5 px-4 bg-terracotta hover:bg-terracottaHover text-white text-sm font-semibold rounded-lg transition-colors disabled:opacity-50"
          >
            {loading ? 'Signing in...' : 'Sign In to Operations Console'}
          </button>
        </form>

        <div className="mt-6 pt-5 border-t border-borderWarm text-xs text-taupe space-y-1">
          <p className="font-semibold text-espresso">Seeded Development Accounts:</p>
          <p>Admin: <span className="font-mono text-espresso">admin@workdo.in</span> / <span className="font-mono text-espresso">Admin@Workdo2026</span></p>
          <p>Hub Staff: <span className="font-mono text-espresso">hubstaff@workdo.in</span> / <span className="font-mono text-espresso">Staff@Workdo2026</span></p>
        </div>
      </div>
    </div>
  );
}
