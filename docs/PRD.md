# Play Now – Product Requirements Document (MVP)

## Goal
Make it as easy to find a game or activity partner as it is to order a ride.

## Personas
- Spontaneous Player: wants to play now, minimal setup
- Organizer/Host: sets a time/place, wants to fill a game
- New-in-Town: looking for partners and recurring groups
- Venue Partner: wants to drive foot traffic and bookings

## Core Use Cases
1. Play Now (instant)
   - Select sport → share location → see nearby open games/players → tap Join → chat/coordinate.
2. Join Scheduled Session
   - Browse upcoming sessions → filter by time/skill/distance → request to join → get accepted → attend.
3. Host a Session
   - Create session (sport, time window, location, capacity, skill) → optional invite → manage roster.
4. Coordinate
   - In-app chat, push notifications, map directions.
5. Rate & Reliability
   - Post-session ratings drive trust and matching quality.

## Functional Requirements (MVP)
- Account: email/phone login, basic profile (name, age band, home area).
- Sports: curated list (basketball, soccer, tennis, running, yoga; extensible).
- Location: foreground geolocation, background refresh optional.
- Matching/Discovery:
  - Nearby active sessions/players with distance and ETAs.
  - Filters: sport, distance, time window, skill band, age band.
  - Instant join or request-to-join based on host settings.
- Sessions:
  - Types: instant (pickup) and scheduled.
  - Capacity, visibility (public/friends/link), cancellation, roster.
- Chat & Notifications:
  - Session chat, push notifications for invites/joins/starts.
- Ratings/Reports:
  - 1–5 reliability rating after sessions, block/report users.
- Premium (toggle-able):
  - Advanced filters, profile views, venue perks.

## Non-Functional Requirements
- Performance: <500 ms p95 for nearby search within 10 km; first result <1 s.
- Accuracy: distance estimates within 50–100 m in urban areas.
- Scalability: 10k concurrent users in metro with <2 s matching response.
- Availability: 99.9% API uptime target.
- Safety/Privacy: rate limits, content moderation hooks, location fuzzing for private profiles.
- Compliance: GDPR/CCPA-ready data deletion/export.

## Success Metrics
- Time to first match suggestion
- Join conversion rate (view → join)
- Session fill rate and attendance rate
- 7-day retention, NPS, average reliability score

## Constraints & Assumptions
- Rely on PostGIS for geospatial queries and radius searches.
- Realtime via WebSockets; fall back to polling if unavailable.
- MVP ships as modular monolith; extract services post-PMF.

## Risks & Mitigations
- Safety: verification, block/report, visibility controls, lightweight ID checks.
- Liquidity cold start: seed sessions, incentives, venue partnerships.
- No-shows: reliability rating and cooldown penalties.

## Phased Rollout
- Alpha (friends and family, 1 city)
- Beta (2–3 cities, add venues)
- GA (multi-city, subscriptions)

## Acceptance Criteria (MVP)
- A new user can create a profile, select a sport, and join a game within 2 minutes.
- Nearby feed shows relevant sessions sorted by score (distance/time/skill).
- Users can host a session, receive joins, and coordinate in chat.
- After a session, participants can rate each other.