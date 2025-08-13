-- Seed minimal data for development

INSERT INTO sports (slug, name) VALUES
  ('basketball', 'Basketball'),
  ('soccer', 'Soccer'),
  ('tennis', 'Tennis'),
  ('running', 'Running'),
  ('yoga', 'Yoga')
ON CONFLICT (slug) DO NOTHING;

-- Example users
INSERT INTO users (id, email, password_hash)
VALUES
  (uuid_generate_v4(), 'alice@example.com', 'dev-only'),
  (uuid_generate_v4(), 'bob@example.com', 'dev-only')
ON CONFLICT DO NOTHING;

-- Example venue
INSERT INTO venues (name, address, location, partner)
VALUES ('Downtown Court', '123 Main St', ST_SetSRID(ST_MakePoint(-122.4194, 37.7749), 4326)::geography, false)
ON CONFLICT DO NOTHING;