# VazhiGuard

**VazhiGuard** is a road-safety emergency response system designed to connect riders, bystanders, and emergency control room operators for faster incident reporting and coordinated response.

> **Status:** Initial monorepo skeleton only — no business logic has been implemented yet.

## Repository Structure

```text
VAZHIGUARD/
├── mobile/       # Flutter mobile app for riders and bystanders
├── dashboard/    # React + Vite (TypeScript) web control room
├── backend/      # Python FastAPI service backed by Firebase Firestore
├── shared/       # Shared types, constants, and mock data
├── .gitignore
└── README.md
```

| Directory | Stack | Purpose |
| --- | --- | --- |
| [`mobile/`](./mobile) | Flutter (Dart) | Rider & bystander mobile app (SOS reporting, status view) |
| [`dashboard/`](./dashboard) | React + Vite + TypeScript | Web control room for monitoring and dispatching incidents |
| [`backend/`](./backend) | Python + FastAPI + Firebase Firestore | REST API and Firestore integration layer |
| [`shared/`](./shared) | JSON / TypeScript / Python | Shared schemas, constants, and placeholder mock data |

## Prerequisites

- **Mobile (`/mobile`):** [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart 3.3+)
- **Dashboard (`/dashboard`):** Node.js 20+ and npm
- **Backend (`/backend`):** Python 3.11+ (or [`uv`](https://docs.astral.sh/uv/))
- **Database (optional for skeleton):** Firebase project with Firestore enabled, or the Firebase Local Emulator Suite

## Running Locally

### 1. Backend (`/backend`)

Using `uv` (recommended):

```bash
cd backend
uv venv
uv pip install -r requirements.txt
copy .env.example .env
uv run uvicorn app.main:app --reload --port 8000
```

Or with standard `venv` + `pip`:

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate      # macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
copy .env.example .env      # macOS/Linux: cp .env.example .env
uvicorn app.main:app --reload --port 8000
```

Verify the health check endpoint:

- Health check: `http://localhost:8000/api/health`
- Interactive API docs: `http://localhost:8000/docs`

> Firebase Firestore is initialized lazily. `/api/health` runs cleanly without credentials and reports `firestore_configured: false` until you configure `GOOGLE_APPLICATION_CREDENTIALS` or `FIRESTORE_EMULATOR_HOST` in `backend/.env`.

Run backend tests:

```bash
cd backend
uv run pytest
```

### 2. Dashboard (`/dashboard`)

```bash
cd dashboard
npm install
npm run dev
```

Open the local URL printed by Vite (default: `http://localhost:5173`).

To type-check and build for production:

```bash
cd dashboard
npm run build
```

### 3. Mobile (`/mobile`)

```bash
cd mobile
# Generate native platform runner folders (android/ios/etc.) if not present yet:
flutter create . --platforms=android,ios
flutter pub get
flutter run
```

Run checks and tests:

```bash
cd mobile
flutter analyze
flutter test
```

## Shared Contracts (`/shared`)

The [`shared/`](./shared) directory holds cross-platform reference definitions so the mobile app, web dashboard, and API stay aligned:

- `shared/constants/app_constants.json` — canonical names, API paths, enums, and defaults
- `shared/types/index.ts` — TypeScript types for `/dashboard`
- `shared/types/schemas.py` — Python enums and `TypedDict` definitions for `/backend`
- `shared/mock_data/` — placeholder incidents and responders JSON for early UI/API prototyping

## Configuration Notes

- Copy `backend/.env.example` to `backend/.env` for local overrides. Never commit `.env` or Firebase service account keys.
- No business logic, authentication, or real-time dispatch is included in this skeleton step.
