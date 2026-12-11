import { useState } from 'react';
import {
  LayoutDashboard,
  ShieldCheck,
  Package,
  ClipboardList,
  Settings,
  LogOut,
  Wrench,
} from 'lucide-react';
import { adminApi, AdminSessionUser, getStoredSession } from './api/client';
import { LoginPage } from './pages/LoginPage';
import { OverviewTab } from './pages/OverviewTab';
import { UsersVerificationsTab } from './pages/UsersVerificationsTab';
import { CatalogHardwareTab } from './pages/CatalogHardwareTab';
import { BookingsPaymentsTab } from './pages/BookingsPaymentsTab';
import { SettingsTrustTab } from './pages/SettingsTrustTab';

type NavKey = 'overview' | 'verifications' | 'hardware' | 'bookings' | 'settings';

export function App() {
  const initial = getStoredSession();
  const [user, setUser] = useState<AdminSessionUser | null>(initial.token ? initial.user : null);
  const [activeNav, setActiveNav] = useState<NavKey>(
    initial.user?.role === 'shop_staff' ? 'hardware' : 'overview'
  );

  if (!user) {
    return (
      <LoginPage
        onSuccess={(u) => {
          setUser(u);
          setActiveNav(u.role === 'shop_staff' ? 'hardware' : 'overview');
        }}
      />
    );
  }

  const isShopStaff = user.role === 'shop_staff';
  const navItems: { key: NavKey; label: string; icon: any; hidden?: boolean }[] = [
    { key: 'overview', label: 'Analytics Overview', icon: LayoutDashboard, hidden: isShopStaff },
    { key: 'verifications', label: 'Users & Worker KYC', icon: ShieldCheck, hidden: isShopStaff },
    { key: 'hardware', label: 'Hardware Hub & Catalog', icon: Package },
    { key: 'bookings', label: 'Bookings & Payments', icon: ClipboardList, hidden: isShopStaff },
    { key: 'settings', label: 'Fees, Disputes & Audit', icon: Settings, hidden: isShopStaff },
  ];

  const handleLogout = async () => {
    await adminApi.logout();
    setUser(null);
  };

  return (
    <div className="min-h-screen bg-alabaster flex flex-col md:flex-row">
      <aside className="w-full md:w-64 bg-white border-b md:border-b-0 md:border-r border-borderWarm flex flex-col justify-between p-4">
        <div>
          <div className="flex items-center gap-2.5 px-2 py-2 mb-6">
            <div className="w-8 h-8 rounded-lg bg-terracotta text-white flex items-center justify-center">
              <Wrench className="w-4 h-4" />
            </div>
            <div>
              <div className="text-sm font-bold tracking-tight text-espresso">WORKDO</div>
              <div className="text-[11px] text-taupe uppercase">{user.admin_role || user.role}</div>
            </div>
          </div>

          <nav className="space-y-1">
            {navItems
              .filter((n) => !n.hidden)
              .map((item) => {
                const Icon = item.icon;
                const active = activeNav === item.key;
                return (
                  <button
                    key={item.key}
                    onClick={() => setActiveNav(item.key)}
                    className={`w-full flex items-center gap-2.5 px-3 py-2.5 rounded-lg text-xs font-semibold transition-colors ${
                      active
                        ? 'bg-[#FCEEE8] text-terracotta'
                        : 'text-taupe hover:bg-sand hover:text-espresso'
                    }`}
                  >
                    <Icon className="w-4 h-4" />
                    <span>{item.label}</span>
                  </button>
                );
              })}
          </nav>
        </div>

        <div className="pt-4 mt-6 border-t border-borderWarm">
          <div className="px-2 mb-3">
            <div className="text-xs font-semibold text-espresso truncate">{user.full_name}</div>
            <div className="text-[11px] text-taupe truncate">{user.email || user.phone}</div>
          </div>
          <button
            onClick={handleLogout}
            className="w-full flex items-center gap-2 px-3 py-2 text-xs font-medium text-[#C84B31] hover:bg-[#FDF0ED] rounded-lg"
          >
            <LogOut className="w-4 h-4" /> Sign Out
          </button>
        </div>
      </aside>

      <main className="flex-1 p-6 md:p-8 max-w-7xl w-full mx-auto">
        {activeNav === 'overview' && <OverviewTab />}
        {activeNav === 'verifications' && <UsersVerificationsTab />}
        {activeNav === 'hardware' && <CatalogHardwareTab />}
        {activeNav === 'bookings' && <BookingsPaymentsTab />}
        {activeNav === 'settings' && <SettingsTrustTab />}
      </main>
    </div>
  );
}

export default App;
