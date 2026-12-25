# VazhiGuard — Project Rules

## Purpose
VazhiGuard is a road-safety emergency response system with three parts:
a Flutter mobile app, a React + Vite web dashboard, and a FastAPI backend
with Firebase. Goal: detect crashes, locate victims, and get help fast.

## Stack
- Mobile: Flutter (Dart)
- Dashboard: React + Vite (TypeScript), Leaflet + OpenStreetMap
- Backend: Python FastAPI, Firebase Firestore
- SMS: free-tier SMS gateway

## Folder structure
/mobile, /dashboard, /backend, /shared

## Code standards
- Clear descriptive names. Comment all sensor, scoring, and routing logic.
- Use TypeScript types and Python type hints everywhere.
- Handle all network calls with try/catch and friendly errors.
- Never hardcode secrets; use environment variables.

## Architecture rules
- Backend is the single source of truth; clients only use the API.
- Real-time updates flow through Firestore listeners, not polling.
- Crash detection, scoring, and SMS fallback are separate tested modules.
- Keep mock data in /shared and consistent with existing incidents.json
  and responders.json shapes.

## Safety-critical rules
- Require all three crash checks: impact spike, speed drop, post-crash stillness.
- Always give a 15-second "I'm OK" cancel window before escalating.
- Never auto-dispatch without operator confirmation unless explicitly enabled.
- Store no personal data for bystander reports.
- Share medical data only during an active emergency.

## UI rules
- Large text, high contrast, clear icons on emergency screens.
- Colors: red alerts, green ready, blue active routes.
- Support English, Hindi, and one regional language.

## Do not
- Do not change the stack, folder structure, or weaken safety rules.
- Do not add features outside the current task.