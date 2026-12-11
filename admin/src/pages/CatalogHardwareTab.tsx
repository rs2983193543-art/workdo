import { useEffect, useState } from 'react';
import { PackagePlus, QrCode, Plus, CheckCircle } from 'lucide-react';
import { adminApi } from '../api/client';
import { StatusBadge } from '../components/StatusBadge';

export function CatalogHardwareTab() {
  const [tab, setTab] = useState<'inventory' | 'pickups' | 'services'>('inventory');
  const [products, setProducts] = useState<any[]>([]);
  const [pickups, setPickups] = useState<any[]>([]);
  const [catalog, setCatalog] = useState<{ categories: any[]; services: any[] }>({ categories: [], services: [] });
  const [tokenInput, setTokenInput] = useState('');
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const [newProd, setNewProd] = useState({
    sku: '',
    name: '',
    category: 'taps',
    description: '',
    unit: 'piece',
    selling_price: '250',
    initial_stock: '20',
  });

  const [newSvc, setNewSvc] = useState({
    category_id: '',
    name: '',
    slug: '',
    description: '',
    base_price_min: '300',
    base_price_max: '800',
    estimated_duration_mins: '60',
    requires_materials: true,
  });

  const load = async () => {
    setError(null);
    try {
      const [p, pk, cat] = await Promise.allSettled([
        adminApi.getHardwareProducts(),
        adminApi.getPickups(),
        adminApi.getCatalog(),
      ]);
      if (p.status === 'fulfilled') setProducts(p.value);
      if (pk.status === 'fulfilled') setPickups(pk.value);
      if (cat.status === 'fulfilled') {
        setCatalog(cat.value);
        if (!newSvc.category_id && cat.value.categories[0]) {
          setNewSvc((s) => ({ ...s, category_id: cat.value.categories[0].id }));
        }
      }
    } catch (e: any) {
      setError(e.message);
    }
  };

  useEffect(() => {
    load();
  }, []);

  const verifyPickup = async (code: string) => {
    setError(null);
    setNotice(null);
    try {
      const res = await adminApi.verifyPickupToken(code.trim());
      setNotice(`${res.message} (${res.token_code})`);
      setTokenInput('');
      load();
    } catch (e: any) {
      setError(e.message);
    }
  };

  const adjustStock = async (productId: string, nextStock: number) => {
    await adminApi.updateProductStock(productId, { available_stock: Math.max(0, nextStock) });
    setNotice('Stock updated');
    load();
  };

  const handleAddProduct = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    try {
      await adminApi.createHardwareProduct({
        ...newProd,
        selling_price: Number(newProd.selling_price),
        initial_stock: Number(newProd.initial_stock),
      });
      setNotice('Hardware product added');
      setNewProd({ sku: '', name: '', category: 'taps', description: '', unit: 'piece', selling_price: '250', initial_stock: '20' });
      load();
    } catch (err: any) {
      setError(err.message);
    }
  };

  const handleAddService = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    try {
      await adminApi.createService({
        ...newSvc,
        base_price_min: Number(newSvc.base_price_min),
        base_price_max: Number(newSvc.base_price_max),
        estimated_duration_mins: Number(newSvc.estimated_duration_mins),
      });
      setNotice('Service created');
      setNewSvc({ ...newSvc, name: '', slug: '', description: '' });
      load();
    } catch (err: any) {
      setError(err.message);
    }
  };

  return (
    <div className="space-y-5">
      <div className="inline-flex bg-sand p-1 rounded-lg border border-borderWarm">
        {(['inventory', 'pickups', 'services'] as const).map((t) => (
          <button
            key={t}
            onClick={() => setTab(t)}
            className={`px-3 py-1.5 text-xs font-semibold rounded-md capitalize ${
              tab === t ? 'bg-white text-espresso shadow-sm' : 'text-taupe'
            }`}
          >
            {t === 'pickups' ? 'Pickup Token Desk' : t === 'inventory' ? 'Hardware Inventory' : 'Service Catalog'}
          </button>
        ))}
      </div>

      {notice && <div className="px-4 py-2 bg-[#EBF1EC] border border-[#C5DBC9] text-sage text-xs rounded-lg">{notice}</div>}
      {error && <div className="px-4 py-2 bg-[#FDF0ED] border border-[#EFC2B8] text-[#C84B31] text-xs rounded-lg">{error}</div>}

      {tab === 'pickups' && (
        <div className="space-y-5">
          <div className="bg-white border border-borderWarm rounded-xl p-5">
            <h3 className="text-sm font-bold text-espresso flex items-center gap-2 mb-3">
              <QrCode className="w-4 h-4 text-terracotta" /> Verify Worker Material Pickup Token
            </h3>
            <div className="flex gap-2 max-w-md">
              <input
                type="text"
                value={tokenInput}
                onChange={(e) => setTokenInput(e.target.value)}
                placeholder="Enter token code (e.g. PKP-123456)"
                className="flex-1 px-3 py-2 text-xs bg-alabaster border border-borderWarm rounded-lg"
              />
              <button
                onClick={() => verifyPickup(tokenInput)}
                disabled={!tokenInput.trim()}
                className="px-4 py-2 bg-terracotta text-white text-xs font-semibold rounded-lg disabled:opacity-50"
              >
                Verify &amp; Release
              </button>
            </div>
          </div>

          <div className="bg-white border border-borderWarm rounded-xl overflow-hidden">
            <table className="w-full text-left text-xs">
              <thead className="bg-sand/60 border-b border-borderWarm text-taupe uppercase">
                <tr>
                  <th className="py-3 px-4">Token</th>
                  <th className="py-3 px-4">Order Code</th>
                  <th className="py-3 px-4">Amount</th>
                  <th className="py-3 px-4">Status</th>
                  <th className="py-3 px-4 text-right">Action</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-borderWarm">
                {pickups.map((pk) => (
                  <tr key={pk.id}>
                    <td className="py-3 px-4 font-mono font-semibold">{pk.token_code}</td>
                    <td className="py-3 px-4">{pk.order_code}</td>
                    <td className="py-3 px-4 tabular-nums">₹{pk.total_amount}</td>
                    <td className="py-3 px-4"><StatusBadge status={pk.status} /></td>
                    <td className="py-3 px-4 text-right">
                      {pk.status !== 'verified' && pk.status !== 'cancelled' && (
                        <button
                          onClick={() => verifyPickup(pk.token_code)}
                          className="inline-flex items-center gap-1 px-2.5 py-1 bg-sage text-white rounded-md font-medium"
                        >
                          <CheckCircle className="w-3.5 h-3.5" /> Verify Pickup
                        </button>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {tab === 'inventory' && (
        <div className="space-y-6">
          <form onSubmit={handleAddProduct} className="bg-white border border-borderWarm rounded-xl p-5 space-y-3">
            <h3 className="text-sm font-bold text-espresso flex items-center gap-2">
              <PackagePlus className="w-4 h-4 text-terracotta" /> Add Hardware Hub Product
            </h3>
            <div className="grid grid-cols-1 md:grid-cols-4 gap-3 text-xs">
              <input required placeholder="SKU (e.g. HW-TAP-099)" value={newProd.sku} onChange={(e) => setNewProd({ ...newProd, sku: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <input required placeholder="Product Name" value={newProd.name} onChange={(e) => setNewProd({ ...newProd, name: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <select value={newProd.category} onChange={(e) => setNewProd({ ...newProd, category: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg">
                <option value="taps">Taps</option>
                <option value="pipes">Pipes</option>
                <option value="electrical_wires">Electrical Wires</option>
                <option value="switches">Switches</option>
                <option value="sockets">Sockets</option>
                <option value="connectors">Connectors</option>
                <option value="plumbing_accessories">Plumbing Accessories</option>
                <option value="other_repair_materials">Other Repair Materials</option>
              </select>
              <input required placeholder="Unit (piece/bundle)" value={newProd.unit} onChange={(e) => setNewProd({ ...newProd, unit: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <input required type="number" placeholder="Price INR" value={newProd.selling_price} onChange={(e) => setNewProd({ ...newProd, selling_price: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <input required type="number" placeholder="Initial Stock" value={newProd.initial_stock} onChange={(e) => setNewProd({ ...newProd, initial_stock: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <input required placeholder="Description" value={newProd.description} onChange={(e) => setNewProd({ ...newProd, description: e.target.value })} className="md:col-span-2 px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
            </div>
            <button type="submit" className="px-4 py-2 bg-terracotta text-white text-xs font-semibold rounded-lg">
              Create Product
            </button>
          </form>

          <div className="bg-white border border-borderWarm rounded-xl overflow-hidden">
            <table className="w-full text-left text-xs">
              <thead className="bg-sand/60 border-b border-borderWarm text-taupe uppercase">
                <tr>
                  <th className="py-3 px-4">SKU</th>
                  <th className="py-3 px-4">Product</th>
                  <th className="py-3 px-4">Category</th>
                  <th className="py-3 px-4">Price</th>
                  <th className="py-3 px-4">Available</th>
                  <th className="py-3 px-4">Reserved</th>
                  <th className="py-3 px-4 text-right">Stock Adjustment</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-borderWarm">
                {products.map((p) => (
                  <tr key={p.id}>
                    <td className="py-3 px-4 font-mono">{p.sku}</td>
                    <td className="py-3 px-4 font-semibold">{p.name}</td>
                    <td className="py-3 px-4 text-taupe">{p.category}</td>
                    <td className="py-3 px-4 tabular-nums">₹{p.selling_price}</td>
                    <td className={`py-3 px-4 font-bold tabular-nums ${p.available_stock <= p.low_stock_threshold ? 'text-[#C84B31]' : 'text-sage'}`}>
                      {p.available_stock} {p.unit}
                    </td>
                    <td className="py-3 px-4 tabular-nums text-taupe">{p.reserved_stock}</td>
                    <td className="py-3 px-4 text-right space-x-1.5">
                      <button onClick={() => adjustStock(p.id, p.available_stock + 10)} className="px-2 py-1 border border-borderWarm rounded hover:bg-sand">+10</button>
                      <button onClick={() => adjustStock(p.id, p.available_stock - 1)} className="px-2 py-1 border border-borderWarm rounded hover:bg-sand">-1</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {tab === 'services' && (
        <div className="space-y-6">
          <form onSubmit={handleAddService} className="bg-white border border-borderWarm rounded-xl p-5 space-y-3">
            <h3 className="text-sm font-bold text-espresso flex items-center gap-2">
              <Plus className="w-4 h-4 text-terracotta" /> Add Marketplace Service
            </h3>
            <div className="grid grid-cols-1 md:grid-cols-4 gap-3 text-xs">
              <select value={newSvc.category_id} onChange={(e) => setNewSvc({ ...newSvc, category_id: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg">
                {catalog.categories.map((c) => (
                  <option key={c.id} value={c.id}>{c.name} ({c.mode_type})</option>
                ))}
              </select>
              <input required placeholder="Service Name" value={newSvc.name} onChange={(e) => setNewSvc({ ...newSvc, name: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <input required placeholder="Slug (e.g. geyser-repair)" value={newSvc.slug} onChange={(e) => setNewSvc({ ...newSvc, slug: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <input required type="number" placeholder="Min Price INR" value={newSvc.base_price_min} onChange={(e) => setNewSvc({ ...newSvc, base_price_min: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <input required type="number" placeholder="Max Price INR" value={newSvc.base_price_max} onChange={(e) => setNewSvc({ ...newSvc, base_price_max: e.target.value })} className="px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
              <input required placeholder="Description" value={newSvc.description} onChange={(e) => setNewSvc({ ...newSvc, description: e.target.value })} className="md:col-span-3 px-3 py-2 bg-alabaster border border-borderWarm rounded-lg" />
            </div>
            <button type="submit" className="px-4 py-2 bg-terracotta text-white text-xs font-semibold rounded-lg">
              Create Service
            </button>
          </form>

          <div className="bg-white border border-borderWarm rounded-xl overflow-hidden">
            <table className="w-full text-left text-xs">
              <thead className="bg-sand/60 border-b border-borderWarm text-taupe uppercase">
                <tr>
                  <th className="py-3 px-4">Service</th>
                  <th className="py-3 px-4">Range (INR)</th>
                  <th className="py-3 px-4">Duration</th>
                  <th className="py-3 px-4">Active</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-borderWarm">
                {catalog.services.map((s) => (
                  <tr key={s.id}>
                    <td className="py-3 px-4 font-semibold">{s.name}</td>
                    <td className="py-3 px-4 tabular-nums">₹{s.base_price_min} - ₹{s.base_price_max}</td>
                    <td className="py-3 px-4">{s.estimated_duration_mins} min</td>
                    <td className="py-3 px-4">
                      <button
                        onClick={async () => {
                          await adminApi.patchService(s.id, { is_active: !s.is_active });
                          load();
                        }}
                        className="text-xs underline text-terracotta"
                      >
                        {s.is_active ? 'Active (Disable)' : 'Inactive (Enable)'}
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}
