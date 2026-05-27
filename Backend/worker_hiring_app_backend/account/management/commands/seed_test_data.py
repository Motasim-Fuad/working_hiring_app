import random
from datetime import date, time, timedelta
from decimal import Decimal

from django.core.management.base import BaseCommand
from django.utils import timezone

from account.models import (
    User, ServiceProviderProfile, CustomerProfile,
    Address, HelperWeeklyAvailability, HelperWallet,
    ProviderVerification, ProviderPayoutMethod,
)
from task.models import ServiceCategory, ServiceSubCategory
from find_worker_config.model_choice import (
    DayStatus, DocumentType, DocumentStatus, WeekDay,
    PayoutMethodType, UserDefault,
)

SERVICE_CATEGORIES = [
    {
        "title": "Plumbing",
        "description": "Pipe repair, drain cleaning, fixture installation and all plumbing services",
        "icon": "plumbing",
        "subcategories": ["Pipe Repair", "Drain Cleaning", "Fixture Installation", "Water Heater"],
    },
    {
        "title": "Cleaning",
        "description": "Home and office cleaning, deep cleaning, move-in/move-out cleaning",
        "icon": "cleaning_services",
        "subcategories": ["Home Cleaning", "Office Cleaning", "Deep Cleaning", "Window Cleaning"],
    },
    {
        "title": "Electrical",
        "description": "Wiring, panel upgrades, lighting installation, electrical repairs",
        "icon": "electrical_services",
        "subcategories": ["Wiring", "Lighting", "Panel Upgrade", "Appliance Repair"],
    },
    {
        "title": "Painting",
        "description": "Interior and exterior painting, wallpaper removal, drywall repair",
        "icon": "painting",
        "subcategories": ["Interior Painting", "Exterior Painting", "Wallpaper", "Drywall Repair"],
    },
    {
        "title": "Moving",
        "description": "Local and long-distance moving, packing, furniture assembly",
        "icon": "moving",
        "subcategories": ["Local Moving", "Long Distance", "Packing Service", "Furniture Assembly"],
    },
    {
        "title": "Gardening",
        "description": "Lawn care, tree trimming, landscape design, garden maintenance",
        "icon": "yard",
        "subcategories": ["Lawn Mowing", "Tree Trimming", "Landscape Design", "Garden Maintenance"],
    },
    {
        "title": "Carpentry",
        "description": "Furniture repair, custom woodwork, deck building, cabinet installation",
        "icon": "carpenter",
        "subcategories": ["Furniture Repair", "Custom Woodwork", "Deck Building", "Cabinet Installation"],
    },
    {
        "title": "HVAC",
        "description": "Heating, ventilation, air conditioning installation and repair",
        "icon": "hvac",
        "subcategories": ["AC Repair", "Furnace Installation", "Duct Cleaning", "HVAC Maintenance"],
    },
]

WORKERS = [
    {
        "first_name": "James", "last_name": "Wilson",
        "email": "james.wilson@test.com", "phone": "+14165551001",
        "company_name": "Wilson Plumbing Pros",
        "details": "Licensed plumber with 10+ years of experience. Specializing in residential plumbing repairs, water heater installation, and emergency pipe fixes. Available 24/7 for urgent calls.",
        "hourly_rate": 65.00, "min_booking_hours": 2,
        "rating": 4.8, "total_jobs": 342, "complete_rate": 96.5,
        "category": "Plumbing", "document_type": "NID",
        "address_line": "245 Queen St East", "city": "Toronto",
        "lat": 43.6532, "lng": -79.3832,
    },
    {
        "first_name": "Maria", "last_name": "Garcia",
        "email": "maria.garcia@test.com", "phone": "+14165551002",
        "company_name": "Maria's Sparkle Clean",
        "details": "Professional cleaning services for homes and offices. Eco-friendly products, attention to detail, and reliable service. Fully insured and bonded.",
        "hourly_rate": 35.00, "min_booking_hours": 3,
        "rating": 4.9, "total_jobs": 518, "complete_rate": 98.2,
        "category": "Cleaning", "document_type": "PASSPORT",
        "address_line": "78 Spadina Ave", "city": "Toronto",
        "lat": 43.6475, "lng": -79.3958,
    },
    {
        "first_name": "David", "last_name": "Chen",
        "email": "david.chen@test.com", "phone": "+14165551003",
        "company_name": "Chen Electrical Solutions",
        "details": "Master electrician specializing in residential and commercial wiring. Panel upgrades, lighting design, and smart home installations. Licensed and insured.",
        "hourly_rate": 80.00, "min_booking_hours": 1,
        "rating": 4.7, "total_jobs": 275, "complete_rate": 94.8,
        "category": "Electrical", "document_type": "DRIVING_LICENSE",
        "address_line": "512 Dundas St W", "city": "Toronto",
        "lat": 43.6510, "lng": -79.4000,
    },
    {
        "first_name": "Sarah", "last_name": "Thompson",
        "email": "sarah.t@test.com", "phone": "+14165551004",
        "company_name": "Thompson Painting Co.",
        "details": "Interior and exterior painting specialist. Premium quality paints, meticulous prep work, and clean finishes. Free color consultation included.",
        "hourly_rate": 45.00, "min_booking_hours": 4,
        "rating": 4.6, "total_jobs": 189, "complete_rate": 92.1,
        "category": "Painting", "document_type": "PASSPORT",
        "address_line": "89 Bloor St W", "city": "Toronto",
        "lat": 43.6686, "lng": -79.3904,
    },
    {
        "first_name": "Mohammed", "last_name": "Ahmed",
        "email": "mohammed.a@test.com", "phone": "+14165551005",
        "company_name": "Swift Movers Toronto",
        "details": "Reliable moving services for local and long-distance relocations. Careful handling, efficient packing, and competitive rates. Truck sizes for any job.",
        "hourly_rate": 55.00, "min_booking_hours": 3,
        "rating": 4.5, "total_jobs": 421, "complete_rate": 91.4,
        "category": "Moving", "document_type": "NID",
        "address_line": "1200 King St W", "city": "Toronto",
        "lat": 43.6397, "lng": -79.4233,
    },
    {
        "first_name": "Emily", "last_name": "Roberts",
        "email": "emily.r@test.com", "phone": "+14165551006",
        "company_name": "Green Thumb Gardens",
        "details": "Landscape designer and gardener with a passion for creating beautiful outdoor spaces. Lawn care, garden design, tree pruning, and seasonal cleanup.",
        "hourly_rate": 40.00, "min_booking_hours": 2,
        "rating": 4.9, "total_jobs": 156, "complete_rate": 97.8,
        "category": "Gardening", "document_type": "DRIVING_LICENSE",
        "address_line": "45 River St", "city": "Toronto",
        "lat": 43.6601, "lng": -79.3582,
    },
    {
        "first_name": "Robert", "last_name": "Kowalski",
        "email": "robert.k@test.com", "phone": "+14165551007",
        "company_name": "Kowalski Custom Carpentry",
        "details": "Skilled carpenter with 15 years of experience. Custom furniture, kitchen cabinets, deck building, and home renovations. Precision craftsmanship guaranteed.",
        "hourly_rate": 70.00, "min_booking_hours": 2,
        "rating": 4.8, "total_jobs": 203, "complete_rate": 95.6,
        "category": "Carpentry", "document_type": "NID",
        "address_line": "760 Yonge St", "city": "Toronto",
        "lat": 43.6715, "lng": -79.3872,
    },
    {
        "first_name": "Lisa", "last_name": "Park",
        "email": "lisa.park@test.com", "phone": "+14165551008",
        "company_name": "Park HVAC Services",
        "details": "Certified HVAC technician. Installation, repair, and maintenance of heating and cooling systems. 24/7 emergency service available. Energy-efficient solutions.",
        "hourly_rate": 75.00, "min_booking_hours": 1,
        "rating": 4.7, "total_jobs": 310, "complete_rate": 93.9,
        "category": "HVAC", "document_type": "PASSPORT",
        "address_line": "300 Front St W", "city": "Toronto",
        "lat": 43.6433, "lng": -79.3874,
    },
    {
        "first_name": "Alex", "last_name": "Johnson",
        "email": "alex.j@test.com", "phone": "+14165551009",
        "company_name": "Johnson Plumbing & Heating",
        "details": "Dual-licensed plumber and gas fitter. Residential and commercial plumbing, boiler installation, radiant floor heating. Family-owned business since 2005.",
        "hourly_rate": 85.00, "min_booking_hours": 2,
        "rating": 4.6, "total_jobs": 267, "complete_rate": 91.8,
        "category": "Plumbing", "document_type": "DRIVING_LICENSE",
        "address_line": "15 Eglinton Ave E", "city": "Toronto",
        "lat": 43.7068, "lng": -79.3979,
    },
    {
        "first_name": "Priya", "last_name": "Sharma",
        "email": "priya.s@test.com", "phone": "+14165551010",
        "company_name": "Priya's Premium Cleaning",
        "details": "Detailed-oriented cleaning professional. Specializing in post-renovation cleaning, Airbnb turnover, and commercial office cleaning. All supplies included.",
        "hourly_rate": 38.00, "min_booking_hours": 2,
        "rating": 4.9, "total_jobs": 445, "complete_rate": 98.9,
        "category": "Cleaning", "document_type": "PASSPORT",
        "address_line": "200 Bay St", "city": "Toronto",
        "lat": 43.6460, "lng": -79.3793,
    },
]

CUSTOMER = {
    "first_name": "Test", "last_name": "Customer",
    "email": "customer@test.com", "phone": "+14165552000",
    "address_line": "100 King St W", "city": "Toronto",
    "lat": 43.6481, "lng": -79.3817,
}

WEEKLY_SCHEDULE = [
    (WeekDay.MON, DayStatus.AVAILABLE, time(8, 0), time(18, 0)),
    (WeekDay.TUE, DayStatus.AVAILABLE, time(8, 0), time(18, 0)),
    (WeekDay.WED, DayStatus.AVAILABLE, time(8, 0), time(18, 0)),
    (WeekDay.THU, DayStatus.AVAILABLE, time(8, 0), time(18, 0)),
    (WeekDay.FRI, DayStatus.AVAILABLE, time(8, 0), time(17, 0)),
    (WeekDay.SAT, DayStatus.AVAILABLE, time(9, 0), time(14, 0)),
    (WeekDay.SUN, DayStatus.OFF, None, None),
]


class Command(BaseCommand):
    help = "Seed test data: verified workers, categories, and a test customer for app testing."

    def handle(self, *args, **options):
        self.stdout.write("Seeding test data...\n")

        # --- Service Categories ---
        categories = self._create_categories()

        # --- Workers ---
        for i, wdata in enumerate(WORKERS):
            self._create_worker(wdata, categories, idx=i + 1)

        # --- Customer ---
        self._create_customer()

        self.stdout.write(self.style.SUCCESS("\nDone. Run the server and test the app."))

    def _create_categories(self):
        cats = {}
        for sc in SERVICE_CATEGORIES:
            cat, created = ServiceCategory.objects.get_or_create(
                title=sc["title"],
                defaults={"description": sc["description"], "icon": sc["icon"]},
            )
            cats[sc["title"]] = cat
            if created:
                self.stdout.write(f"  Created category: {cat.title}")
            for sub in sc["subcategories"]:
                ServiceSubCategory.objects.get_or_create(
                    category=cat, title=sub,
                    defaults={"description": f"{sub} under {cat.title}"},
                )
        return cats

    def _create_worker(self, wdata, categories, idx):
        # User
        user, created = User.objects.get_or_create(
            email=wdata["email"],
            defaults={
                "username": wdata["email"].split("@")[0],
                "phone": wdata["phone"],
                "first_name": wdata["first_name"],
                "last_name": wdata["last_name"],
                "role": "USER",
                "default_profile": UserDefault.PROVIDER,
                "is_phone_verified": True,
                "is_email_verified": True,
                "status": "ACTIVE",
            },
        )
        if created:
            self.stdout.write(f"[{idx}] Created user: {user.full_name} ({user.email})")
        else:
            user.first_name = wdata["first_name"]
            user.last_name = wdata["last_name"]
            user.default_profile = UserDefault.PROVIDER
            user.is_phone_verified = True
            user.is_email_verified = True
            user.save()

        # Address
        address, _ = Address.objects.get_or_create(
            user=user,
            address_line=wdata["address_line"],
            defaults={
                "city": wdata["city"],
                "lat": wdata["lat"],
                "lng": wdata["lng"],
                "is_default": True,
            },
        )

        # ServiceProviderProfile
        profile, created = ServiceProviderProfile.objects.get_or_create(
            user=user,
            defaults={
                "company_name": wdata["company_name"],
                "details": wdata["details"],
                "hourly_rate": Decimal(str(wdata["hourly_rate"])),
                "min_booking_hours": wdata["min_booking_hours"],
                "office_location": address,
                "is_verified": True,
                "availability_status": True,
                "rating": wdata["rating"],
                "total_jobs": wdata["total_jobs"],
                "complete_rate": wdata["complete_rate"],
            },
        )
        if not created:
            profile.company_name = wdata["company_name"]
            profile.details = wdata["details"]
            profile.hourly_rate = Decimal(str(wdata["hourly_rate"]))
            profile.min_booking_hours = wdata["min_booking_hours"]
            profile.office_location = address
            profile.is_verified = True
            profile.rating = wdata["rating"]
            profile.total_jobs = wdata["total_jobs"]
            profile.complete_rate = wdata["complete_rate"]
            profile.save()

        # Service category
        cat = categories.get(wdata["category"])
        if cat and not profile.service_category.filter(pk=cat.pk).exists():
            profile.service_category.add(cat)

        # ProviderVerification (APPROVED)
        verif, v_created = ProviderVerification.objects.get_or_create(
            provider=profile,
            defaults={
                "document_type": wdata["document_type"],
                "full_name": f"{wdata['first_name']} {wdata['last_name']}",
                "document_id": f"DOC-{random.randint(100000, 999999)}",
                "dob": date(1985 + random.randint(0, 12), random.randint(1, 12), random.randint(1, 28)),
                "is_verified": True,
                "status": DocumentStatus.APPROVED,
            },
        )
        if not v_created:
            verif.document_type = wdata["document_type"]
            verif.is_verified = True
            verif.status = DocumentStatus.APPROVED
            verif.save()

        # Weekly availability
        for day, day_status, start, end in WEEKLY_SCHEDULE:
            HelperWeeklyAvailability.objects.get_or_create(
                provider=profile,
                day=day,
                defaults={
                    "day_status": day_status,
                    "start_time": start,
                    "end_time": end,
                },
            )

        # Wallet
        total_payout = Decimal(random.randint(5000, 35000))
        HelperWallet.objects.get_or_create(
            provider=profile,
            defaults={
                "total_payout": total_payout,
                "upcoming_payout": Decimal(random.randint(200, 2000)),
                "available_payout": Decimal(random.randint(0, 2000)),
                "payout_processing": Decimal(0),
            },
        )

        # Payout method (Bank)
        ProviderPayoutMethod.objects.get_or_create(
            provider=profile,
            method_type=PayoutMethodType.BANK,
            defaults={
                "account_holder_name": f"{wdata['first_name']} {wdata['last_name']}",
                "bank_name": random.choice(["TD Canada Trust", "RBC Royal Bank", "Scotiabank", "BMO", "CIBC"]),
                "account_number": f"****{random.randint(1000, 9999)}",
                "ifsc_code": f"IFSC{random.randint(100000, 999999)}",
                "is_verified": True,
                "is_default": True,
            },
        )

    def _create_customer(self):
        cdata = CUSTOMER
        user, created = User.objects.get_or_create(
            email=cdata["email"],
            defaults={
                "username": "testcustomer",
                "phone": cdata["phone"],
                "first_name": cdata["first_name"],
                "last_name": cdata["last_name"],
                "role": "USER",
                "default_profile": UserDefault.CUSTOMER,
                "is_phone_verified": True,
                "is_email_verified": True,
                "status": "ACTIVE",
            },
        )
        if created:
            self.stdout.write(f"  Created customer: {user.full_name} ({user.email})")

        Address.objects.get_or_create(
            user=user,
            address_line=cdata["address_line"],
            defaults={
                "city": cdata["city"],
                "lat": cdata["lat"],
                "lng": cdata["lng"],
                "is_default": True,
            },
        )

        CustomerProfile.objects.get_or_create(
            user=user,
            defaults={"is_verified": True},
        )
