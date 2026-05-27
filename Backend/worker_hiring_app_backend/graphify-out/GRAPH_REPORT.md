# Graph Report - .  (2026-05-24)

## Corpus Check
- Corpus is ~31,764 words - fits in a single context window. You may not need a graph.

## Summary
- 1017 nodes · 5625 edges · 86 communities (31 shown, 55 thin omitted)
- Extraction: 34% EXTRACTED · 66% INFERRED · 0% AMBIGUOUS · INFERRED: 3687 edges (avg confidence: 0.5)
- Token cost: 297,334 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Admin Panel Registration|Admin Panel Registration]]
- [[_COMMUNITY_Authentication & Social Login|Authentication & Social Login]]
- [[_COMMUNITY_View Logic & Model Choices|View Logic & Model Choices]]
- [[_COMMUNITY_Real-time Chat & Notifications|Real-time Chat & Notifications]]
- [[_COMMUNITY_Core Admin & Slides|Core Admin & Slides]]
- [[_COMMUNITY_Admin Serializers & Analytics|Admin Serializers & Analytics]]
- [[_COMMUNITY_Account & Profile Views|Account & Profile Views]]
- [[_COMMUNITY_Account Schema Evolution|Account Schema Evolution]]
- [[_COMMUNITY_Core Business Models|Core Business Models]]
- [[_COMMUNITY_Model Lifecycle Hooks|Model Lifecycle Hooks]]
- [[_COMMUNITY_Django App Configuration|Django App Configuration]]
- [[_COMMUNITY_Passport OCR & Data Extraction|Passport OCR & Data Extraction]]
- [[_COMMUNITY_User Language Middleware|User Language Middleware]]
- [[_COMMUNITY_Error Handling & API Response|Error Handling & API Response]]
- [[_COMMUNITY_Deployment Configuration|Deployment Configuration]]
- [[_COMMUNITY_Claude IDE Settings|Claude IDE Settings]]
- [[_COMMUNITY_Payment Transaction Views|Payment Transaction Views]]
- [[_COMMUNITY_Management Commands|Management Commands]]
- [[_COMMUNITY_Vercel Deployment Routing|Vercel Deployment Routing]]
- [[_COMMUNITY_Social Login Providers|Social Login Providers]]
- [[_COMMUNITY_Account Initial Migration|Account Initial Migration]]
- [[_COMMUNITY_Account Migration 0002|Account Migration 0002]]
- [[_COMMUNITY_ActivityLog User Type Migration|ActivityLog User Type Migration]]
- [[_COMMUNITY_SavedHelper Migration|SavedHelper Migration]]
- [[_COMMUNITY_HelperWallet Provider Migration|HelperWallet Provider Migration]]
- [[_COMMUNITY_Provider Profile Views Migration|Provider Profile Views Migration]]
- [[_COMMUNITY_Slot Exception Order Migration|Slot Exception Order Migration]]
- [[_COMMUNITY_Slot Exception Active Migration|Slot Exception Active Migration]]
- [[_COMMUNITY_ActivityLog Metadata Migration|ActivityLog Metadata Migration]]
- [[_COMMUNITY_Provider Profile Timestamps Migration|Provider Profile Timestamps Migration]]
- [[_COMMUNITY_Provider Verification DOB Migration|Provider Verification DOB Migration]]
- [[_COMMUNITY_Chat Notify Initial Migration|Chat Notify Initial Migration]]
- [[_COMMUNITY_Chat Notify Migration 0002|Chat Notify Migration 0002]]
- [[_COMMUNITY_Core Initial Migration|Core Initial Migration]]
- [[_COMMUNITY_Core Migration 0002|Core Migration 0002]]
- [[_COMMUNITY_Ticket Options Migration|Ticket Options Migration]]
- [[_COMMUNITY_WSGI Application Entry|WSGI Application Entry]]
- [[_COMMUNITY_ActivityLog User Type Migration|ActivityLog User Type Migration]]
- [[_COMMUNITY_Notification Profile Migration|Notification Profile Migration]]
- [[_COMMUNITY_Admin Wallet Migration|Admin Wallet Migration]]
- [[_COMMUNITY_Notification Fields Migration|Notification Fields Migration]]
- [[_COMMUNITY_Notification Metadata Migration|Notification Metadata Migration]]
- [[_COMMUNITY_Helper Availability Day Migration|Helper Availability Day Migration]]
- [[_COMMUNITY_Review Timestamp Migration|Review Timestamp Migration]]
- [[_COMMUNITY_Notification Receiver Migration|Notification Receiver Migration]]
- [[_COMMUNITY_Chat Message Options Migration|Chat Message Options Migration]]
- [[_COMMUNITY_Payment Transaction Relations Migration|Payment Transaction Relations Migration]]
- [[_COMMUNITY_ActivityLog Status Migration|ActivityLog Status Migration]]
- [[_COMMUNITY_Payment Transaction Cleanup Migration|Payment Transaction Cleanup Migration]]
- [[_COMMUNITY_Admin Wallet Deletion Migration|Admin Wallet Deletion Migration]]
- [[_COMMUNITY_Customer Profile Options Migration|Customer Profile Options Migration]]
- [[_COMMUNITY_Provider Verification Name Migration|Provider Verification Name Migration]]
- [[_COMMUNITY_Task Initial Migration|Task Initial Migration]]
- [[_COMMUNITY_Order Subcategory Migration|Order Subcategory Migration]]
- [[_COMMUNITY_Order Changes Request Migration|Order Changes Request Migration]]
- [[_COMMUNITY_Order Working Hour Migration|Order Working Hour Migration]]
- [[_COMMUNITY_Review Relations Migration|Review Relations Migration]]
- [[_COMMUNITY_Payment Entity ID Migration|Payment Entity ID Migration]]
- [[_COMMUNITY_Order Refund Migration|Order Refund Migration]]
- [[_COMMUNITY_Order Status Migration|Order Status Migration]]
- [[_COMMUNITY_Demo API Format|Demo API Format]]
- [[_COMMUNITY_Python Runtime Version|Python Runtime Version]]
- [[_COMMUNITY_Base Admin Class|Base Admin Class]]
- [[_COMMUNITY_Payment Detail Serializer|Payment Detail Serializer]]
- [[_COMMUNITY_Order Management Flow|Order Management Flow]]
- [[_COMMUNITY_Slot Management Flow|Slot Management Flow]]
- [[_COMMUNITY_OTP Signup Request|OTP Signup Request]]
- [[_COMMUNITY_OTP Signup Verify|OTP Signup Verify]]

## God Nodes (most connected - your core abstractions)
1. `UserDefault` - 153 edges
2. `UserRole` - 152 edges
3. `OrderStatus` - 111 edges
4. `ServiceProviderProfile` - 103 edges
5. `Address` - 98 edges
6. `HelperWeeklyAvailability` - 95 edges
7. `CustomerPaymentMethod` - 95 edges
8. `ProviderPayoutMethod` - 95 edges
9. `SavedHelper` - 93 edges
10. `HelperWallet` - 92 edges

## Surprising Connections (you probably didn't know these)
- `Django manage.py entry point` --conceptually_related_to--> `Docker Compose Backend Service`  [INFERRED]
  manage.py → docker-compose.yml
- `ChatRoom` --uses--> `UserRole`  [INFERRED]
  chat_notify/models.py → find_worker_config/model_choice.py
- `Meta` --uses--> `UserRole`  [INFERRED]
  chat_notify/models.py → find_worker_config/model_choice.py
- `ChatMessage` --uses--> `UserRole`  [INFERRED]
  chat_notify/models.py → find_worker_config/model_choice.py
- `CustomOffer` --uses--> `UserRole`  [INFERRED]
  chat_notify/models.py → find_worker_config/model_choice.py

## Hyperedges (group relationships)
- **Real-Time Chat and Notification System** — chat_notify_consumers_chatconsumer, chat_notify_consumers_notificationconsumer, chat_notify_middleware_jwtauthmiddleware, chat_notify_routing_websocket_urlpatterns, chat_notify_utils_push_notification, chat_notify_utils_push_notify_role, chat_notify_utils_push_notify_all [EXTRACTED 1.00]
- **Message with Attachments and Custom Offers** — chat_notify_models_chatmessage, chat_notify_models_attachment, chat_notify_models_customoffer, chat_notify_models_chatroom [EXTRACTED 1.00]
- **REST + WebSocket Dual Access Pattern** — chat_notify_views_chatroomviewsets, chat_notify_views_chatroommessageviewsets, chat_notify_urls_router, chat_notify_routing_websocket_urlpatterns, chat_notify_consumers_chatconsumer [EXTRACTED 1.00]
- **Standardized API Response Pattern** — finder_utils_updatemodelviewset, finder_utils_updatereadonlymodelviewset, finder_exceptions_customexceptionhandler [INFERRED 0.95]
- **Admin Backend Stack** — core_admin_views_dashboardapiview, core_admin_views_adminauthviews, core_admin_views_adminuserviews, core_admin_views_adminproviderviews, core_admin_views_admincustomerviews, core_admin_views_adminorderviewset, core_admin_views_paymenttransactionviewsets, core_admin_views_orderrefundviewsets [INFERRED 0.95]
- **Helper Discovery Pipeline** — core_views_helperlistviewset, core_serializers_helperserializer, core_paginations_defaultpagination, core_services_slotstatusengine_slotstatusengine [INFERRED 0.85]
- **Order Lifecycle Management** — task_order, task_orderchangesrequest, task_orderrefundrequest, task_reviewandrating, task_paymenttransaction, task_customerorderviewset, task_providerorderviewset [EXTRACTED 1.00]
- **Slot Validation via SlotStatusEngine** — task_sethourserializer, task_proposenewtimeserializer, task_proposenewtimeactionserializer, core_slotstatusengine, account_helperslotexception [EXTRACTED 1.00]
- **Counter Offer & Order Changes Flow** — task_counterserializer, task_orderchangesrequest, task_customerorderviewset, task_providerorderviewset [EXTRACTED 1.00]
- **OTP-Based Authentication Flow** — account_models_otp, account_utils_generate_otp, account_utils_get_otp_object, account_serializers_loginotprequestserializer, account_serializers_loginotpverifyserializer, account_authviews_loginotprequestview, account_authviews_loginotpverifyview, account_authviews_signupotprequestview, account_authviews_signupotpverifyview, account_serializers_signupserializer, account_authviews_signupviews, account_authviews_passwordresetrequestview, account_authviews_passwordresetconfirmview [EXTRACTED 1.00]
- **Dual-Role User Profile Architecture (Customer and Provider)** — account_models_user, account_models_customerprofile, account_models_serviceproviderprofile, account_views_currentuserinfoview, account_serializers_currentuserinfoserializer, account_serializers_currentuserhelperserializer, account_views_createuserhelperview, account_views_currentuserhelperview [EXTRACTED 1.00]
- **Provider Availability and Scheduling System** — account_models_serviceproviderprofile, account_models_helperweeklyavailability, account_models_helperspecialdate, account_models_helperslotexception, account_models_helperstrike, account_views_helperweeklyavailabilityviewset [EXTRACTED 1.00]
- **ServiceProviderProfile Schema Evolution** — account_migration_0001_initial, account_migration_0002_initial, account_migration_0009_serviceproviderprofile_total_profile_view, account_migration_0014_serviceproviderprofile_created_at_and_more, account_model_serviceproviderprofile [EXTRACTED 1.00]
- **ActivityLog Schema Evolution** — account_migration_0001_initial, account_migration_0003_activitylog_user_type, account_migration_0004_alter_activitylog_user_type, account_migration_0008_activitylog_status_alter_activitylog_user, account_migration_0012_remove_activitylog_metadata_activitylog_message, account_model_activitylog [EXTRACTED 1.00]
- **Provider Slot Scheduling System** — account_model_helperslotexception, account_model_helperspecialdate, account_model_helperweeklyavailability, account_model_serviceproviderprofile [EXTRACTED 1.00]

## Communities (86 total, 55 thin omitted)

### Community 0 - "Admin Panel Registration"
Cohesion: 0.14
Nodes (98): AbstractBaseUser, ActivityLogAdmin, AddressAdmin, CustomerPaymentMethodAdmin, CustomerProfileAdmin, OTPAdmin, ProviderPayoutMethodAdmin, ProviderVerificationAdmin (+90 more)

### Community 1 - "Authentication & Social Login"
Cohesion: 0.05
Nodes (50): AppleLoginAPIView, ChangePasswordView, GoogleLoginAPIView, LoginOTPRequestView, LoginOTPVerifyView, PasswordLoginViews, PasswordResetConfirmView, PasswordResetRequestView (+42 more)

### Community 2 - "View Logic & Model Choices"
Cohesion: 0.09
Nodes (59): get_date_slot_list(), CreateAPIView, ChangesRequestType, OrderChangesRequestStatus, OrderStatus, PaymentAction, PaymentCurrencyType, PaymentTransactionType (+51 more)

### Community 3 - "Real-time Chat & Notifications"
Cohesion: 0.05
Nodes (54): AsyncWebsocketConsumer, BaseMiddleware, chat_notify Django App, AttachmentInline, ChatMessageAdmin, ChatRoomAdmin, CustomOfferInline, ChatControlDashboard (Unfold Dashboard) (+46 more)

### Community 4 - "Core Admin & Slides"
Cohesion: 0.08
Nodes (42): previous_image_delete_os(), AddOfferVoucherAdmin, AdminWalletAdmin, CustomerScreenSlideAdmin, SignUpSliderAdmin, TicketAdmin, TicketReplyAdmin, Helper Discovery Pipeline (+34 more)

### Community 5 - "Admin Serializers & Analytics"
Cohesion: 0.10
Nodes (42): AdminCreateSerializer, AdminCustomerSerializer, AdminLoginSerializer, AdminOrderAttachmentSerializer, AdminOrderChangesRequestSerializer, AdminOrderPaymentTransactionSerializer, AdminOrderSerializer, AdminProviderSerializer (+34 more)

### Community 6 - "Account & Profile Views"
Cohesion: 0.05
Nodes (11): add_helper(), add_slot_exception(), add_voucher(), remove_helper(), set_default(), set_weekly_availability(), special_date(), update_availability() (+3 more)

### Community 7 - "Account Schema Evolution"
Cohesion: 0.12
Nodes (38): Migration 0001 Initial - Create all base models, Migration 0002 Initial - Add FK relations and constraints, Migration 0003 - Add user_type to ActivityLog, Migration 0004 - Alter ActivityLog user_type choices, Migration 0005 - Create SavedHelper model, Migration 0006 - Alter HelperWeeklyAvailability day choices, Migration 0007 - Add provider FK to HelperWallet, Migration 0008 - Add status to ActivityLog, make user nullable (+30 more)

### Community 8 - "Core Business Models"
Cohesion: 0.10
Nodes (36): CustomerProfile, HelperSlotException, ServiceProviderProfile, AdminWallet, DefaultPagination, handle_log_engine, SlotStatusEngine, PaymentTransactionModule (+28 more)

### Community 10 - "Django App Configuration"
Cohesion: 0.20
Nodes (5): AccountConfig, AppConfig, WalletConfig, CoreConfig, JobConfig

### Community 14 - "Error Handling & API Response"
Cohesion: 0.50
Nodes (4): Standardized API Response, custom_exception_handler, UpdateModelViewSet, UpdateReadOnlyModelViewSet

### Community 15 - "Deployment Configuration"
Cohesion: 0.50
Nodes (4): Docker Compose Backend Service, Django manage.py entry point, Python Package Dependencies, Vercel Deployment Configuration

### Community 17 - "Payment Transaction Views"
Cohesion: 0.67
Nodes (3): UpdateReadOnlyModelViewSet, PaymentTransactionSerializer, PaymentTransactionViewSets

## Knowledge Gaps
- **72 isolated node(s):** `builds`, `routes`, `Migration`, `Migration`, `Migration` (+67 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **55 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `UserDefault` connect `Real-time Chat & Notifications` to `Admin Panel Registration`, `Authentication & Social Login`, `View Logic & Model Choices`, `Core Admin & Slides`, `Admin Serializers & Analytics`?**
  _High betweenness centrality (0.147) - this node is a cross-community bridge._
- **Why does `UserRole` connect `Authentication & Social Login` to `Admin Panel Registration`, `View Logic & Model Choices`, `Real-time Chat & Notifications`, `Core Admin & Slides`, `Admin Serializers & Analytics`?**
  _High betweenness centrality (0.116) - this node is a cross-community bridge._
- **Why does `OrderStatus` connect `View Logic & Model Choices` to `Admin Panel Registration`, `Authentication & Social Login`, `Core Admin & Slides`, `Admin Serializers & Analytics`?**
  _High betweenness centrality (0.032) - this node is a cross-community bridge._
- **Are the 139 inferred relationships involving `UserDefault` (e.g. with `ChatRoom` and `Meta`) actually correct?**
  _`UserDefault` has 139 INFERRED edges - model-reasoned connections that need verification._
- **Are the 139 inferred relationships involving `UserRole` (e.g. with `ChatRoom` and `Meta`) actually correct?**
  _`UserRole` has 139 INFERRED edges - model-reasoned connections that need verification._
- **Are the 100 inferred relationships involving `OrderStatus` (e.g. with `TicketReplySerializer` and `Meta`) actually correct?**
  _`OrderStatus` has 100 INFERRED edges - model-reasoned connections that need verification._
- **Are the 79 inferred relationships involving `ServiceProviderProfile` (e.g. with `DateStatus` and `DayStatus`) actually correct?**
  _`ServiceProviderProfile` has 79 INFERRED edges - model-reasoned connections that need verification._