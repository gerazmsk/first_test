-- Play Now – Data Model (PostgreSQL + PostGIS)

-- Extensions
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Domain types
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'session_type') THEN
    CREATE TYPE session_type AS ENUM ('instant', 'scheduled');
  END IF;
END $$;

-- Core tables
CREATE TABLE IF NOT EXISTS sports (
  id SERIAL PRIMARY KEY,
  slug TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  email TEXT UNIQUE,
  phone TEXT UNIQUE,
  password_hash TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS user_profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  full_name TEXT,
  birthdate DATE,
  bio TEXT,
  home_city TEXT,
  avatar_url TEXT,
  reliability_score NUMERIC(3,2) DEFAULT 5.00,
  rating_count INT DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Skill per sport (band 1..5 for MVP)
CREATE TABLE IF NOT EXISTS user_sport_profiles (
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  sport_id INT REFERENCES sports(id) ON DELETE CASCADE,
  skill_band INT CHECK (skill_band BETWEEN 1 AND 5),
  PRIMARY KEY (user_id, sport_id)
);

-- Venues (optional partner integrations)
CREATE TABLE IF NOT EXISTS venues (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  address TEXT,
  location GEOGRAPHY(Point, 4326) NOT NULL,
  partner BOOLEAN DEFAULT FALSE,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_venues_location ON venues USING GIST (location);

-- Sessions (games/activities)
CREATE TABLE IF NOT EXISTS sessions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  type session_type NOT NULL,
  sport_id INT NOT NULL REFERENCES sports(id) ON DELETE RESTRICT,
  host_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title TEXT,
  description TEXT,
  location GEOGRAPHY(Point, 4326) NOT NULL,
  venue_id UUID REFERENCES venues(id) ON DELETE SET NULL,
  start_time TIMESTAMPTZ NOT NULL,
  end_time TIMESTAMPTZ,
  capacity INT NOT NULL CHECK (capacity >= 1),
  current_count INT NOT NULL DEFAULT 1 CHECK (current_count >= 0),
  required_skill_band INT CHECK (required_skill_band BETWEEN 1 AND 5),
  visibility TEXT NOT NULL DEFAULT 'public', -- public, friends, link
  status TEXT NOT NULL DEFAULT 'open',      -- open, full, canceled, closed
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_sessions_location ON sessions USING GIST (location);
CREATE INDEX IF NOT EXISTS idx_sessions_sport_time ON sessions (sport_id, start_time);
CREATE INDEX IF NOT EXISTS idx_sessions_status ON sessions (status) WHERE status = 'open';

-- Participants
CREATE TABLE IF NOT EXISTS session_participants (
  session_id UUID REFERENCES sessions(id) ON DELETE CASCADE,
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'player', -- player, host
  status TEXT NOT NULL DEFAULT 'joined', -- joined, pending, declined, left
  joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (session_id, user_id)
);

-- Invitations (direct invites / requests)
CREATE TABLE IF NOT EXISTS invitations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  session_id UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  from_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  to_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'pending', -- pending, accepted, declined, expired
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_invitations_to_user ON invitations (to_user_id, status);

-- Ephemeral search requests (for Play Now)
CREATE TABLE IF NOT EXISTS search_requests (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  sport_id INT NOT NULL REFERENCES sports(id) ON DELETE CASCADE,
  location GEOGRAPHY(Point, 4326) NOT NULL,
  radius_km NUMERIC(6,2) NOT NULL DEFAULT 5.00,
  earliest_start TIMESTAMPTZ,
  latest_start TIMESTAMPTZ,
  min_skill_band INT,
  max_skill_band INT,
  min_age INT,
  max_age INT,
  status TEXT NOT NULL DEFAULT 'active', -- active, canceled, expired
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_search_requests_location ON search_requests USING GIST (location);
CREATE INDEX IF NOT EXISTS idx_search_requests_status ON search_requests (status) WHERE status = 'active';

-- Chat (session-scoped for MVP)
CREATE TABLE IF NOT EXISTS chats (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  session_id UUID UNIQUE NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS chat_messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  chat_id UUID NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
  sender_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  sent_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_chat_messages_chat_time ON chat_messages (chat_id, sent_at DESC);

-- Ratings / Reviews
CREATE TABLE IF NOT EXISTS ratings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  rater_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  ratee_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  session_id UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  score INT NOT NULL CHECK (score BETWEEN 1 AND 5),
  comment TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (rater_user_id, ratee_user_id, session_id)
);
CREATE INDEX IF NOT EXISTS idx_ratings_ratee ON ratings (ratee_user_id);

-- Subscriptions (premium)
CREATE TABLE IF NOT EXISTS subscriptions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  provider TEXT, -- e.g., stripe
  provider_customer_id TEXT,
  plan TEXT,
  status TEXT NOT NULL DEFAULT 'inactive', -- active, past_due, canceled
  current_period_end TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS idx_subscriptions_user ON subscriptions (user_id) WHERE status = 'active';

-- Devices (push)
CREATE TABLE IF NOT EXISTS devices (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  platform TEXT NOT NULL, -- ios, android, web
  token TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_devices_user ON devices (user_id);

-- Safety
CREATE TABLE IF NOT EXISTS user_blocks (
  blocker_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  blockee_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_user_id, blockee_user_id)
);

CREATE TABLE IF NOT EXISTS user_reports (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  reporter_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reported_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Helper view: open sessions with derived fields
CREATE OR REPLACE VIEW open_sessions AS
SELECT s.*,
       ST_X(ST_AsText(s.location::geometry)) AS lon,
       ST_Y(ST_AsText(s.location::geometry)) AS lat
FROM sessions s
WHERE s.status = 'open';