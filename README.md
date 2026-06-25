# GatePass — Society Visitor Management System

A Flutter mobile application for managing visitor entry, parking allocation, and security verification at gated residential societies. Built with Supabase (PostgreSQL + Auth + Realtime + RLS).

## Features

- **Visitor Pass Creation** — Residents create digital passes with auto-generated 6-digit codes and QR codes
- **QR Code Scanning** — Security guards verify passes via camera scan or manual code entry
- **Parking Management** — Real-time visitor parking slot visualization with automatic FCFS allocation
- **Role-Based Access** — Resident, Security Guard, and Admin dashboards
- **Realtime Updates** — Admin dashboard with live society metrics via Supabase Realtime
- **Auto-Expiry** — Passes expire automatically via pg_cron (every 5 minutes)
- **Data Retention** — 6-month archive with 12-month auto-delete via scheduled jobs
- **Push Notifications** — Firebase Cloud Messaging infrastructure (requires Firebase config)

## Architecture

```
Flutter App (Riverpod)
    ↓
Supabase Flutter SDK
    ↓
Supabase Cloud
├── PostgreSQL (8 tables + RLS + triggers)
├── GoTrue (Auth)
└── Realtime (WebSocket subscriptions)
```

## Database Tables

| Table | Purpose |
|-------|---------|
| `societies` | Society configuration (admin-managed) |
| `profiles` | User profiles with role-based access |
| `parking_slots` | Visitor parking bays (realtime status) |
| `visitor_passes` | Visitor passes with QR codes |
| `visit_logs` | Entry/exit audit trail |
| `parking_waitlist` | FCFS queue when parking is full |
| `notifications` | Per-role notification queue |
| `visit_logs_archive` | 6-month retention archive |

## Getting Started

### Prerequisites

- Flutter 3.12+
- Supabase project (free tier works)
- (Optional) Firebase project for push notifications

### 1. Clone & Install

```bash
git clone https://github.com/YOUR_USERNAME/gatepass-app.git
cd gatepass-app
flutter pub get
```

### 2. Database Setup

Run the SQL migrations in your Supabase SQL Editor (in order):

1. `supabase/migrations/20260624185127_setup_gatepass_schema.sql`
2. `supabase/fix_profiles_trigger.sql`
3. `supabase/quick_fix.sql`
4. `supabase/migrations/20260625_fix_rls_infinite_recursion.sql`
5. `supabase/migrations/20260625_fix_assigned_slot_type.sql`
6. `supabase/migrations/20260625_cron_expiry_and_rls_fix.sql`

> Enable the **pg_cron** extension in Supabase Dashboard → Database → Extensions.

### 3. Configure Environment

Copy `.env.example` to `.env` and fill in your Supabase credentials.

Run with `--dart-define`:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your-anon-key
```

### 4. (Optional) Firebase Push Notifications

1. Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com)
2. Add an Android app (package: `com.society.gatepass.gatepass_app`)
3. Download `google-services.json` into `android/app/`
4. Uncomment the Google Services plugin in `android/app/build.gradle.kts`

## User Roles

| Role | Can | Cannot |
|------|-----|--------|
| **Resident** | Create/cancel passes, view history, extend duration | Modify parking slots |
| **Security** | Verify QR, walk-in entry, assign slots, mark exit, override | Change system settings |
| **Admin** | Manage users, slots, analytics, reports, generate reports | — |

## Tech Stack

- **Flutter 3.12** (Dart)
- **Supabase Flutter 2.15** — Auth, Database, Realtime, RLS
- **Firebase Core + Messaging** — Push notifications
- **Riverpod 2.5** — State management
- **mobile_scanner 6.0** — QR code scanning
- **qr_flutter 4.1** — QR code generation
- **PostgreSQL** — with RLS, triggers, pg_cron, enums

## License

MIT
