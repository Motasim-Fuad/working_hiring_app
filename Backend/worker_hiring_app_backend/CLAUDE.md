# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Django management (run from this directory)
python manage.py runserver              # development server (default :8000)
python manage.py runserver 0.0.0.0:8001 # bind all interfaces
python manage.py migrate                # apply migrations
python manage.py makemigrations         # generate migrations
python manage.py createsuperuser        # create admin user
python manage.py shell                  # Django shell (auto-imports models via django-extensions)
python manage.py test                   # run all tests
python manage.py test account.tests     # run tests for a single app
python manage.py test account.tests.SomeTestCase  # run a single test case
python manage.py collectstatic          # collect static files (for production)

# ASGI server (for WebSocket support via Channels/Daphne)
daphne -p 8000 find_worker_config.asgi:application

# Docker
docker-compose up -d                    # start backend (migrates + gunicorn on :8001)
docker-compose down                     # stop
```

## Architecture

### Stack

- **Django 6.0** + **DRF 3.17** with **SimpleJWT** for JWT auth (access/refresh tokens)
- **Django Channels 4.3** + **Daphne** for WebSockets (chat + notifications)
- **SQLite** by default; PostgreSQL supported via commented-out `dj_database_url` in settings
- **django-unfold** admin panel (custom dashboard at `chat_notify.admin.dashboard.chat.ChatControlDashboard`)
- **django-encrypted-model-fields** for encrypting sensitive fields (bank account numbers)
- **django-auditlog** + **django-simple-history** for audit trails
- **drf-spectacular** for OpenAPI schema at `/api/schema/`, Swagger at `/api/docs/`, Redoc at `/api/redoc/`
- **Whitenoise** for static files; **django-cors-headers** with `CORS_ORIGIN_ALLOW_ALL = True`
- **Google Cloud Vision** for document verification

### Project structure

```
find_worker_config/          # Django project config
├── settings.py              # All settings (DRF, JWT, Channels, Unfold, email, etc.)
├── urls.py                  # Root URL conf — mounts all app routes under /api/v1/
├── asgi.py                  # ASGI app: HTTP (Django) + WebSocket (Channels with JWT middleware)
├── wsgi.py                  # WSGI app for gunicorn/Vercel
├── permissions.py           # Custom DRF permissions (IsCustomer, IsServiceProvider, HasCustomerProfileSafeModeTypeHeader, etc.)
├── exceptions.py            # Custom DRF exception handler — wraps all errors as {status: bool, message: str}
├── model_choice.py          # All TextChoices/IntegerChoices enums used across models
└── utils.py

account/                     # Users, auth, profiles, payment methods
├── models.py                # User (custom), CustomerProfile, ServiceProviderProfile, Address,
│                            #   HelperWeeklyAvailability, HelperWallet, PaymentMethod, OTP, Referral, Voucher, ActivityLog
├── managers.py              # CustomUserManager (email as USERNAME_FIELD)
├── auth_views.py            # Password login, OTP login/signup flow, Google social auth, token refresh/verify, password reset
├── views.py                 # Profile CRUD, addresses, availability, payment/payout methods, referrals, vouchers, activity
├── serializers.py
├── middleware.py            # UserLanguageMiddleware — sets translation from user prefs or session
├── signals.py
├── urls.py                  # auth + user/profile routes (ViewSets + APIViews)
└── utils.py

task/                        # Service categories, orders, reviews, payments
├── models.py                # ServiceCategory, ServiceSubCategory, Order, OrderChangesRequest,
│                            #   ReviewAndRating, OrderRefundRequest, PaymentTransaction
├── views.py
├── serializers.py
├── services.py
└── urls.py

chat_notify/                 # Real-time chat & notifications
├── models.py                # ChatRoom, ChatMessage, Attachment, CustomOffer, Notification
├── consumers.py             # ChatConsumer (chat_{roomId} group), NotificationConsumer (notify_{userId} group)
├── routing.py               # WebSocket URL patterns: ws/chat/<roomId>/<profileType>/, ws/notification/
├── middleware.py             # JWT auth middleware for WebSocket connections (extracts token from header or ?token= query param)
├── views.py
├── serializers.py
├── admin/dashboard/chat.py  # Custom Unfold admin dashboard
└── urls.py

core/                        # Shared resources (tickets, site settings, admin APIs)
├── models.py                # Ticket, TicketReply, SignUpSlider, CustomerScreenSlide, AdminWallet
├── views.py                 # TicketViewSet, site slides, helper list
├── admin_views.py           # Admin-specific APIs (AdminAuthViews, AdminUserViews, AdminProviderViews, etc.)
├── services/                # LogActivityEngine and other shared services
│   └── log_engine.py
└── urls.py

locale/zh/                   # Chinese translations
```

### Custom User model & dual-role design

`account.User` replaces Django's default user. Users have a `role` (USER, ADMIN) and `default_profile` (CUSTOMER, PROVIDER). A user can have both a `CustomerProfile` and a `ServiceProviderProfile` via OneToOne — the `default_profile` field determines which "mode" they're in. Profile-specific requests must send a `profile-type` HTTP header (`customer` or `provider`) for permission checks.

### API response format

The custom exception handler (`find_worker_config.exceptions.custom_exception_handler`) standardizes all error responses to `{"status": false, "message": "..."}` . Success responses follow `{"status": true, "data": {...}}` (with an optional `message` field).

### WebSocket authentication

WebSocket connections authenticate via a Bearer token in the `Authorization` header, or as a `?token=` query parameter. The `JWTAuthMiddleware` in `chat_notify.middleware` validates the JWT and attaches the user to the scope. Unauthenticated connections are denied.

### Permissions

Custom DRF permissions in `find_worker_config/permissions.py` use the `profile-type` header:
- `HasCustomerProfileSafeModeTypeHeader` — read allowed for any authenticated user; write ops require the header to match `customer`
- `ForCustomerProfile` / `ForProviderProfile` — header must match and user must have the corresponding profile
- `IsAdmin` / `ForAdminProfile` — checks `user.role == ADMIN`
- `IsValidFrontendRequest` — validates `X-FRONTEND-KEY` header and `Origin` against configured values

### Activity logging

`LogActivityEngine` (in `core/services/log_engine.py`) is used throughout auth and profile views. It creates `ActivityLog` records (with GenericForeignKey for the affected entity, IP, user type, action, status) and can also send `Notification` objects.

### Environment variables

Loaded from `.env` via `python-dotenv`. Key variables: `SECRET_KEY`, `DEBUG`, `ALLOWED_HOSTS`, `CSRF_TRUSTED_ORIGINS`, `FRONTEND_APP_KEY`, `FIELD_ENCRYPTION_KEY`, `DATABASE_URL` (optional PostgreSQL), `MEDIA_ROOT`, `SERVE_MEDIA`.

### Deployment

- **Docker**: `docker-compose.yml` builds from `Dockerfile`, runs `migrate` then gunicorn with 3 workers on `:8001`
- **Vercel**: `vercel.json` routes all requests through `find_worker_config/wsgi.py`
- **Heroku**: `Procfile` runs gunicorn via `find_worker_config.wsgi`
- **Python version**: 3.11.8 (pinned in `runtime.txt`)
