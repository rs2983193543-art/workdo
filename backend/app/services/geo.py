from __future__ import annotations

import math


EARTH_RADIUS_KM = 6371.0


def haversine_km(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    """Compute great-circle distance in kilometers between two WGS84 coordinates."""
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    d_phi = math.radians(lat2 - lat1)
    d_lambda = math.radians(lng2 - lng1)

    a = (
        math.sin(d_phi / 2.0) ** 2
        + math.cos(phi1) * math.cos(phi2) * (math.sin(d_lambda / 2.0) ** 2)
    )
    c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(1.0 - a))
    return round(EARTH_RADIUS_KM * c, 3)


def estimate_eta_minutes(distance_km: float, avg_city_speed_kmh: float = 22.0) -> int:
    """Estimate travel ETA in minutes for urban two-wheeler/van dispatch."""
    if distance_km <= 0.15:
        return 1
    minutes = (distance_km / max(avg_city_speed_kmh, 5.0)) * 60.0
    return max(2, int(round(minutes)))
