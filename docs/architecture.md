# Architecture Overview (MVP)

## High-Level Components
- Mobile app (React Native/Flutter)
- API Gateway / Backend (Node.js/NestJS or Go)
- Matching service (module) with geospatial queries
- WebSocket gateway for realtime updates
- PostgreSQL + PostGIS for relational + geospatial data
- Redis for caching, queues, and presence state
- Object storage (images/avatars)
- Push notifications (FCM/APNs)

```mermaid
graph TD
  A[Mobile App] -- HTTPS --> B(API Backend)
  A -- WS --> C(WebSocket Gateway)
  B --> D[(PostgreSQL + PostGIS)]
  B --> E[(Redis)]
  B -- Pub/Sub --> C
  B --> F[Object Storage]
  B --> G[Push Provider]
```

## Key Data Flows
- Play Now search: client sends sport + location + constraints → backend fetches candidates via PostGIS radius → score with `matching_service` → return top N; subscribe for updates via WS.
- Session lifecycle: host creates session → participants request/join → roster updates → chat room created → session ends → trigger rating prompts.

```mermaid
sequenceDiagram
  participant U as User
  participant API as API Backend
  participant DB as PostGIS DB
  participant S as Matching
  participant WS as WebSocket
  U->>API: POST /match/now {sport, lat, lng, radius}
  API->>DB: ST_DWithin + filters
  API->>S: score(candidates, user_prefs)
  S-->>API: ranked list
  API-->>U: 200 [top matches]
  U-->>WS: subscribe session updates
  API-->>WS: push roster/availability changes
```

## Technology Choices
- PostGIS: `geography(Point, 4326)` columns with GiST indexes for accurate meters.
- Redis: presence, rate limiting, queueing (BullMQ / RQ), matchmaking cache.
- WebSockets: Socket.IO namespaces per session; fall back to polling.
- Auth: JWT access + refresh, short-lived; optional phone OTP.

## Deployment (suggested)
- Containerized services (Docker). One app service for MVP (modular monolith).
- Managed Postgres (with PostGIS) and Redis.
- CDN/object storage for static assets.
- Observability: OpenTelemetry, structured logs, metrics (p95 latencies, match conversion).

## Scaling Notes
- Read scaling: cache hot session lists by city/sport; near-real-time invalidation on roster changes.
- Write scaling: debounced re-scoring; event-driven updates when sessions fill/cancel.
- Geospatial: start with 3–10 km radius; expand with diminishing weights when supply is low.
- Safety: centralized moderation hooks for reports and abusive chat content.