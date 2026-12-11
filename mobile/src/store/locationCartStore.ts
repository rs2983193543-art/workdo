import { create } from 'zustand';
import { HardwareProduct } from '../api/types';

export interface SelectedLocation {
  latitude: number;
  longitude: number;
  addressLabel: string;
  addressLine1: string;
  addressId?: string;
}

export interface CartItem {
  product: HardwareProduct;
  quantity: number;
}

interface LocationCartState {
  location: SelectedLocation;
  cart: CartItem[];
  setLocation: (loc: SelectedLocation) => void;
  addToCart: (product: HardwareProduct) => void;
  updateQty: (productId: string, qty: number) => void;
  clearCart: () => void;
}

export const useLocationCartStore = create<LocationCartState>((set, get) => ({
  location: {
    latitude: 26.2319,
    longitude: 78.2255,
    addressLabel: 'City Center / MITS Zone',
    addressLine1: 'MITS Road, Thatipur, Gwalior, MP',
  },
  cart: [],

  setLocation: (location) => set({ location }),

  addToCart: (product) => {
    const existing = get().cart.find((i) => i.product.id === product.id);
    if (existing) {
      if (existing.quantity >= product.available_stock) return;
      set({
        cart: get().cart.map((i) =>
          i.product.id === product.id ? { ...i, quantity: i.quantity + 1 } : i
        ),
      });
      return;
    }
    if (product.available_stock <= 0) return;
    set({ cart: [...get().cart, { product, quantity: 1 }] });
  },

  updateQty: (productId, qty) => {
    if (qty <= 0) {
      set({ cart: get().cart.filter((i) => i.product.id !== productId) });
      return;
    }
    set({
      cart: get().cart.map((i) =>
        i.product.id === productId
          ? { ...i, quantity: Math.min(qty, i.product.available_stock) }
          : i
      ),
    });
  },

  clearCart: () => set({ cart: [] }),
}));
