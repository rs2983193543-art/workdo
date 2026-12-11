from __future__ import annotations

from datetime import datetime, timezone
from decimal import Decimal

from sqlalchemy.orm import Session

from app.core.security import hash_password
from app.models import (
    Address,
    AdminUser,
    CustomerProfile,
    HardwareShop,
    Inventory,
    PlatformSetting,
    Product,
    Service,
    ServiceCategory,
    User,
    WorkerAvailability,
    WorkerDocument,
    WorkerLocation,
    WorkerProfile,
    WorkerService,
)


def seed_database(db: Session) -> None:
    """Idempotent seed for WORKDO categories, services, hardware hub, settings, and baseline accounts."""
    now = datetime.now(timezone.utc)

    # 1. Platform Settings
    default_settings = [
        ("matching_radius_km", {"value": 5.0}, "Default worker matching radar radius in kilometers"),
        ("request_expiry_seconds", {"value": 300}, "Default booking request expiration window in seconds"),
        ("max_matching_retries", {"value": 3}, "Maximum matching retry attempts before expiration"),
        ("job_pin_ttl_minutes", {"value": 240}, "Job-start 4-digit PIN expiration in minutes"),
        ("job_pin_max_attempts", {"value": 5}, "Maximum PIN verification attempts before temporary lock"),
        (
            "platform_fees",
            {"INSTANT": 29.0, "DAILY": 49.0, "PRO": 99.0},
            "Workdo platform service fee by category mode (INR)",
        ),
    ]
    for key, val, desc in default_settings:
        if not db.query(PlatformSetting).filter(PlatformSetting.key == key).first():
            db.add(PlatformSetting(key=key, value_json=val, description=desc))

    # 2. Service Categories
    categories_spec = [
        {
            "slug": "instant",
            "name": "Instant Repair",
            "mode_type": "INSTANT",
            "description": "Urgent on-demand repairs dispatched within 30 minutes across your 5 km zone.",
            "icon_name": "zap",
            "base_platform_fee": Decimal("29.00"),
            "sort_order": 1,
        },
        {
            "slug": "daily",
            "name": "Daily Help",
            "mode_type": "DAILY",
            "description": "Background-verified recurring household staff, maids, cooks, and housekeeping.",
            "icon_name": "calendar-check",
            "base_platform_fee": Decimal("49.00"),
            "sort_order": 2,
        },
        {
            "slug": "pro",
            "name": "Pro Specialists",
            "mode_type": "PRO",
            "description": "Certified engineers, painters, and technical specialists for larger home projects.",
            "icon_name": "briefcase",
            "base_platform_fee": Decimal("99.00"),
            "sort_order": 3,
        },
    ]
    cat_by_slug: dict[str, ServiceCategory] = {}
    for c in categories_spec:
        existing = db.query(ServiceCategory).filter(ServiceCategory.slug == c["slug"]).first()
        if not existing:
            existing = ServiceCategory(**c)
            db.add(existing)
            db.flush()
        cat_by_slug[c["slug"]] = existing

    # 3. Services
    services_spec = [
        ("instant", "Electrician Repair", "electrician-repair", "Wiring faults, MCB trips, fan & switchboard installation.", "zap", 250, 650, 45, True, True),
        ("instant", "Plumber & Leak Fix", "plumber-leak-fix", "Tap replacement, pipeline leakage, sink & drainage clearing.", "droplets", 250, 700, 60, True, True),
        ("instant", "AC Technician", "ac-technician", "Split/window AC servicing, cooling diagnostics & gas refill.", "wind", 450, 1400, 75, True, True),
        ("instant", "Carpenter Repair", "carpenter-repair", "Door hinges, smart locks, wardrobe & furniture repair.", "hammer", 300, 850, 60, True, False),
        ("daily", "House Maid", "house-maid", "Daily sweeping, mopping, utensil cleaning & surface dusting.", "sparkles", 400, 750, 90, False, True),
        ("daily", "Home Cook", "home-cook", "Hygienic home-style breakfast, lunch & dinner preparation.", "utensils", 500, 950, 90, False, True),
        ("daily", "Housekeeping Staff", "housekeeping-staff", "Deep kitchen, bathroom & home sanitization maintenance.", "shield-check", 450, 900, 120, False, False),
        ("pro", "Interior & Exterior Painter", "painter-pro", "Putty finish, damp-proofing, primer & texture wall painting.", "paintbrush", 1500, 5000, 240, True, True),
        ("pro", "Civil & Site Engineer", "civil-engineer", "Structural inspection, renovation layout & waterproofing audit.", "compass", 1200, 3800, 120, False, True),
        ("pro", "Electrical Systems Engineer", "electrical-engineer", "3-phase load planning, inverter backup & earthing audit.", "cpu", 950, 2800, 120, True, False),
    ]
    svc_by_slug: dict[str, Service] = {}
    for cat_slug, name, slug, desc, icon, pmin, pmax, dur, req_mat, pop in services_spec:
        existing = db.query(Service).filter(Service.slug == slug).first()
        if not existing:
            existing = Service(
                category_id=cat_by_slug[cat_slug].id,
                name=name,
                slug=slug,
                description=desc,
                icon_name=icon,
                base_price_min=Decimal(str(pmin)),
                base_price_max=Decimal(str(pmax)),
                estimated_duration_mins=dur,
                requires_materials=req_mat,
                is_popular=pop,
                is_active=True,
            )
            db.add(existing)
            db.flush()
        svc_by_slug[slug] = existing

    # 4. Admin & Shop Staff Users
    admin_user = db.query(User).filter(User.phone == "+919000000001").first()
    if not admin_user:
        admin_user = User(
            phone="+919000000001",
            email="admin@workdo.in",
            full_name="Satendra Admin",
            role="admin",
            password_hash=hash_password("Admin@Workdo2026"),
            is_active=True,
            is_phone_verified=True,
        )
        db.add(admin_user)
        db.flush()
        db.add(
            AdminUser(
                user_id=admin_user.id,
                admin_role="super_admin",
                permissions=[
                    "analytics:read",
                    "users:manage",
                    "workers:verify",
                    "catalog:manage",
                    "hardware:manage",
                    "pickups:verify",
                    "bookings:manage",
                    "payments:read",
                    "settings:manage",
                    "complaints:manage",
                    "audit:read",
                ],
                department="Central Operations",
                last_login_at=now,
            )
        )

    staff_user = db.query(User).filter(User.phone == "+919000000002").first()
    if not staff_user:
        staff_user = User(
            phone="+919000000002",
            email="hubstaff@workdo.in",
            full_name="Gwalior Hub Storekeeper",
            role="shop_staff",
            password_hash=hash_password("Staff@Workdo2026"),
            is_active=True,
            is_phone_verified=True,
        )
        db.add(staff_user)
        db.flush()
        db.add(
            AdminUser(
                user_id=staff_user.id,
                admin_role="shop_staff",
                permissions=["hardware:manage", "pickups:verify"],
                department="Hardware Hub Desk",
            )
        )

    # 5. Hardware Shop & Inventory
    shop = db.query(HardwareShop).filter(HardwareShop.code == "GWL-HUB-01").first()
    if not shop:
        shop = HardwareShop(
            name="WORKDO Central Hardware Hub - City Center",
            code="GWL-HUB-01",
            phone="+917512400100",
            email="hub-gwalior@workdo.in",
            address="Plot 14, Patel Nagar Main Road, City Center, Gwalior",
            city="Gwalior",
            latitude=26.2124,
            longitude=78.1872,
            opening_hours="08:00 AM - 09:30 PM",
            is_active=True,
            manager_user_id=staff_user.id,
        )
        db.add(shop)
        db.flush()

    products_spec = [
        ("HW-TAP-001", "Jaquar Continental Brass Bib Cock Tap", "taps", "Heavy-duty quarter-turn chrome plated brass tap.", "piece", "480.00", 42),
        ("HW-PIP-002", "Astral CPVC Pipe 1/2 inch (3 Meter)", "pipes", "High-temperature SDR-11 CPVC hot & cold water pipe.", "length", "310.00", 60),
        ("HW-WIR-003", "Havells 2.5 sq.mm FR Copper Wire (10m Cut)", "electrical_wires", "Flame-retardant multi-strand copper wiring coil.", "bundle", "340.00", 55),
        ("HW-SWT-004", "Anchor Roma 16A Modular Power Switch", "switches", "Heavy-duty 16A modular switch for AC/geyser points.", "piece", "145.00", 90),
        ("HW-SOC-005", "Legrand 6A/16A Multi-Pin Socket", "sockets", "Shuttered universal safety socket module.", "piece", "195.00", 75),
        ("HW-CON-006", "Brass CPVC Elbow & Tee Connector Kit (4-Pack)", "connectors", "Leak-proof threaded brass transition fittings.", "pack", "220.00", 50),
        ("HW-PLM-007", "PTFE Teflon Tape & Solvent Cement Combo", "plumbing_accessories", "50ml CPVC solvent cement plus 3 high-density PTFE rolls.", "combo", "130.00", 110),
        ("HW-REP-008", "Dr. Fixit Crack Seal & Wall Anchor Kit", "other_repair_materials", "Waterproof crack filler paste with 20 heavy wall plugs & screws.", "kit", "260.00", 45),
    ]
    for sku, name, cat, desc, unit, price, stock in products_spec:
        prod = db.query(Product).filter(Product.sku == sku).first()
        if not prod:
            prod = Product(
                shop_id=shop.id,
                sku=sku,
                name=name,
                category=cat,
                description=desc,
                image_url=f"https://placehold.co/400x300/F2ECE1/231F1E?text={sku}",
                unit=unit,
                selling_price=Decimal(price),
                is_active=True,
            )
            db.add(prod)
            db.flush()
            db.add(
                Inventory(
                    shop_id=shop.id,
                    product_id=prod.id,
                    available_stock=stock,
                    reserved_stock=0,
                    low_stock_threshold=10,
                )
            )

    # 6. Sample Customer
    cust_user = db.query(User).filter(User.phone == "+919900112233").first()
    if not cust_user:
        cust_user = User(
            phone="+919900112233",
            email="aarav.verma@example.com",
            full_name="Aarav Verma",
            role="customer",
            is_active=True,
            is_phone_verified=True,
        )
        db.add(cust_user)
        db.flush()
        addr = Address(
            user_id=cust_user.id,
            label="Home",
            address_line1="Flat 302, Shantiniketan Residency, Near MITS Gate",
            landmark="Opposite MITS College, Racecourse Road",
            city="Gwalior",
            state="Madhya Pradesh",
            postal_code="474005",
            latitude=26.2319,
            longitude=78.2255,
            is_default=True,
        )
        db.add(addr)
        db.flush()
        db.add(
            CustomerProfile(
                user_id=cust_user.id,
                preferred_language="en",
                default_address_id=addr.id,
            )
        )

    # 7. Sample Verified Workers across Gwalior 5km Zone
    workers_spec = [
        (
            "+919826299887",
            "Rameshwar Sharma",
            8,
            "Lashkar & City Center, Gwalior",
            26.2155,
            78.1965,
            ["plumber-leak-fix", "carpenter-repair"],
            "rameshwar@okicici",
            4.88,
            142,
        ),
        (
            "+919826288776",
            "Manoj Kushwah",
            6,
            "Thatipur & Morar, Gwalior",
            26.2280,
            78.2190,
            ["electrician-repair", "ac-technician", "electrical-engineer"],
            "manoj.workdo@oksbi",
            4.82,
            96,
        ),
        (
            "+919826277665",
            "Sunita Devi",
            5,
            "City Center & Patel Nagar, Gwalior",
            26.2165,
            78.2040,
            ["house-maid", "home-cook", "housekeeping-staff"],
            "sunitadevi@ybl",
            4.91,
            210,
        ),
        (
            "+919826266554",
            "Vivek Tiwari",
            9,
            "Phoolbagh & MITS Road, Gwalior",
            26.2210,
            78.2095,
            ["painter-pro", "civil-engineer"],
            "vivektiwari@okhdfcbank",
            4.79,
            58,
        ),
    ]
    for phone, name, exp, area, lat, lng, skill_slugs, upi, rating_avg, completed in workers_spec:
        wuser = db.query(User).filter(User.phone == phone).first()
        if not wuser:
            wuser = User(
                phone=phone,
                full_name=name,
                role="worker",
                is_active=True,
                is_phone_verified=True,
            )
            db.add(wuser)
            db.flush()
            wp = WorkerProfile(
                user_id=wuser.id,
                bio=f"Verified WORKDO specialist with {exp} years field experience in {area}.",
                experience_years=exp,
                service_area=area,
                home_address=area,
                service_radius_km=5.0,
                verification_status="verified",
                verified_by_admin_id=admin_user.id,
                verified_at=now,
                bank_account_holder=name,
                bank_account_number_masked="XXXX-XXXX-4821",
                bank_ifsc="SBIN0001234",
                upi_id=upi,
                rating_avg=rating_avg,
                rating_count=completed,
                total_completed_jobs=completed,
            )
            db.add(wp)
            db.flush()
            db.add(
                WorkerAvailability(
                    worker_profile_id=wp.id,
                    is_online=True,
                    status="available",
                    last_online_at=now,
                )
            )
            db.add(
                WorkerLocation(
                    worker_profile_id=wp.id,
                    latitude=lat,
                    longitude=lng,
                    area_name=area,
                )
            )
            db.add(
                WorkerDocument(
                    worker_profile_id=wp.id,
                    doc_type="aadhaar",
                    document_number_masked="XXXX-XXXX-9012",
                    file_url="https://placehold.co/600x400/F2ECE1/231F1E?text=KYC+Verified",
                    storage_key=f"seed/kyc/{wp.id}_aadhaar.png",
                    mime_type="image/png",
                    verification_status="approved",
                    reviewed_by_admin_id=admin_user.id,
                    reviewed_at=now,
                )
            )
            for s_slug in skill_slugs:
                if s_slug in svc_by_slug:
                    db.add(
                        WorkerService(
                            worker_profile_id=wp.id,
                            service_id=svc_by_slug[s_slug].id,
                            is_active=True,
                        )
                    )

    db.commit()
