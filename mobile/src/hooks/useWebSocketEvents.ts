import { useEffect, useRef } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { getWsUrl } from '../api/client';
import { useAuthStore } from '../store/authStore';

export function useWebSocketEvents(onEvent?: (event: string, data: any) => void) {
  const token = useAuthStore((s) => s.accessToken);
  const queryClient = useQueryClient();
  const cbRef = useRef(onEvent);
  cbRef.current = onEvent;

  useEffect(() => {
    if (!token) return;
    let closed = false;
    let ws: WebSocket | null = null;

    const connect = () => {
      if (closed) return;
      ws = new WebSocket(`${getWsUrl()}?token=${encodeURIComponent(token)}`);
      ws.onmessage = (evt) => {
        try {
          const msg = JSON.parse(evt.data);
          const evName = msg.event as string;
          if (evName?.startsWith('booking.') || evName?.startsWith('worker.') || evName?.startsWith('hardware.') || evName?.startsWith('payment.')) {
            queryClient.invalidateQueries({ queryKey: ['bookings'] });
            queryClient.invalidateQueries({ queryKey: ['booking'] });
            queryClient.invalidateQueries({ queryKey: ['workerRadar'] });
            queryClient.invalidateQueries({ queryKey: ['workerDashboard'] });
            queryClient.invalidateQueries({ queryKey: ['notifications'] });
          }
          cbRef.current?.(evName, msg.data);
        } catch {
          // ignore non-json frames
        }
      };
      ws.onclose = () => {
        if (!closed) {
          setTimeout(connect, 4000);
        }
      };
    };

    connect();
    return () => {
      closed = true;
      ws?.close();
    };
  }, [token, queryClient]);
}
