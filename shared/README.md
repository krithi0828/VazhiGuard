# Shared Contracts (`/shared`)

Cross-platform types, constants, and mock data shared across VazhiGuard's three components (`/mobile`, `/dashboard`, and `/backend`).

## Structure

```text
shared/
├── constants/
│   └── app_constants.json   # Language-agnostic source of truth for constants & enums
├── types/
│   ├── index.ts             # TypeScript interfaces & types for /dashboard
│   └── schemas.py           # Zero-dependency Python enums & TypedDicts for /backend
└── mock_data/
    ├── incidents.json       # Sample emergency incident records (placeholder)
    └── responders.json      # Sample responder unit records (placeholder)
```

> All mock records are synthetic placeholder data for initial UI/API scaffolding only.
