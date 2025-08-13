# Play Now – Documentation Pack (MVP)

A real-time, location-based sports/activity matching app. This pack contains a PRD, architecture, data model (SQL), matching algorithm spec, and an OpenAPI draft for the MVP.

## Files
- PRD: [docs/PRD.md](./PRD.md)
- Architecture: [docs/architecture.md](./architecture.md)
- Data model (SQL): [docs/data_model.sql](./data_model.sql)
- Matching algorithm: [docs/matching_algorithm.md](./matching_algorithm.md)
- OpenAPI v3 draft: [docs/openapi.yml](./openapi.yml)

## MVP scope
- Play Now: instantly find/join pickup games nearby
- Scheduled sessions: post or join upcoming games
- Filters: sport, distance, time window, skill, age
- Real-time coordination: in-app chat + push notifications
- Reliability: ratings/reviews and host controls

## Suggested tech (MVP)
- Backend API: Node.js (NestJS) or Go
- Database: PostgreSQL + PostGIS (geospatial)
- Cache/queue: Redis (caching, job scheduling)
- Realtime: WebSockets (Socket.IO) or Server-Sent Events
- Mobile: React Native or Flutter
- Maps: Mapbox or Google Maps

## Next steps
1. Start Postgres+PostGIS locally and apply schema:
   - `docker compose -f ops/docker-compose.yml up -d`
   - `psql postgresql://playnow:playnow@localhost:5432/playnow -f docs/data_model.sql`
   - `psql postgresql://playnow:playnow@localhost:5432/playnow -f docs/seed.sql`
2. Stand up a skeleton API using `docs/openapi.yml` as the contract.
3. Implement the "Play Now" matching flow per `docs/matching_algorithm.md`.
4. Build a thin mobile client with map view, session cards, and join flow.
5. Add push notifications and basic chat for coordination.

## Non-goals (initial MVP)
- Payments beyond simple subscription flags
- Complex social graphs; keep to contacts and mutuals
- Full venue booking integrations beyond basic placeholders