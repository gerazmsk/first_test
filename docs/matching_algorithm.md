# Matching Algorithm (MVP)

## Problem
Given a user intent (sport, location, time window, constraints), surface the best nearby sessions or players in real time.

## Entities
- SearchRequest: user_id, sport_id, location, radius_km, earliest_start, latest_start, skill_band, age_band
- Session: sport_id, location, start_time, end_time, capacity/max, current_count, required_skill_band, visibility
- UserProfile: reliability_score, cancellation_rate, rating_count

## Candidate Retrieval
- Use PostGIS radius query: `ST_DWithin(session.location, user.location, radius_meters)`
- Filter by:
  - `session.sport_id = search.sport_id`
  - Time window overlap with `(session.start_time, session.end_time)`
  - Visibility (public or allowed via invites)
  - Skill/age band compatibility (broad match then score)
- Expand radius progressively when candidate count < threshold (e.g., 10 → 15 → 20 km)

## Scoring Model (weighted sum)
Normalize each term to [0,1]. Final score = sum(weight_i * feature_i).
- DistanceScore: 1 - min(distance_km / radius_km, 1)
- TimeProximityScore: how close to desired start; for instant play, reward sooner
- SkillFitScore: 1 - min(|user_skill - session_skill| / max_band_gap, 1)
- CapacityUrgencyScore: favor sessions close to filling, avoid already full
- ReliabilityScore: host reliability (e.g., map 3.0–5.0 to 0–1)
- SocialAffinityScore: mutuals or past co-plays (optional, 0 if none)
- FreshnessScore: newer sessions get a boost

Default weights (tune later):
- Distance 0.30, Time 0.20, Skill 0.20, Capacity 0.10, Reliability 0.15, Freshness 0.05

## Pseudocode
```python
from typing import List

WEIGHTS = {
  "distance": 0.30,
  "time": 0.20,
  "skill": 0.20,
  "capacity": 0.10,
  "reliability": 0.15,
  "freshness": 0.05,
}

def score_session(user, search, session, now):
    distance_km = haversine_km(search.location, session.location)
    distance_score = 1.0 - min(distance_km / max(search.radius_km, 0.1), 1.0)

    # Time proximity: reward sessions within desired window; instant favors soonest start
    time_score = time_proximity(now, search, session)

    # Skill fit: map bands to numeric, then absolute gap
    user_skill = user.skill_by_sport.get(search.sport_id, default_band())
    session_skill = session.skill_band
    skill_gap = abs(user_skill - session_skill)
    skill_score = 1.0 - min(skill_gap / MAX_BAND_GAP, 1.0)

    # Capacity urgency: sigmoid around ~80% full, zero if full
    fill_ratio = session.current_count / max(session.capacity, 1)
    capacity_score = 0.0 if fill_ratio >= 1.0 else sigmoid((fill_ratio - 0.8) * 10)

    reliability_score = map_rating_to_unit(session.host_reliability)
    freshness_score = recency_to_unit(session.created_at, now)

    total = (
        WEIGHTS["distance"] * distance_score +
        WEIGHTS["time"] * time_score +
        WEIGHTS["skill"] * skill_score +
        WEIGHTS["capacity"] * capacity_score +
        WEIGHTS["reliability"] * reliability_score +
        WEIGHTS["freshness"] * freshness_score
    )
    return total

def rank_candidates(user, search, candidates, now):
    return sorted(candidates, key=lambda s: score_session(user, search, s, now), reverse=True)
```

## Real-time Updates
- Trigger re-scoring events when:
  - New session created, session updated (location/time/capacity), participant joined/left.
  - User changes search, moves >100 m, or time window shifts.
- Debounce updates (e.g., 300–500 ms) and coalesce multiple changes.
- Push deltas over WS to subscribed clients; include new rank and reason.

## Fairness & Abuse Prevention
- Cooldown for frequent cancels/no-shows; dampen reliability score.
- Diversity in results: do not show same host exclusively; introduce exploration.
- Rate limits per user and per IP.

## Observability
- Log feature values and scores (sampled) to tune weights.
- Track acceptance and post-session outcomes for feedback loop.