-- Seed posts along University Park, TX → New York City route
-- Using a mix of author IDs for variety

-- First create a couple fake "other users" for variety
INSERT INTO auth.users (id, email, raw_user_meta_data, created_at, updated_at, instance_id, aud, role, encrypted_password, email_confirmed_at, confirmation_token)
VALUES
  ('aaaaaaaa-1111-4000-a000-000000000001', 'alex@seenic.test', '{"display_name": "Alex Rivera"}', NOW(), NOW(), '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', '$2a$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ012', NOW(), ''),
  ('aaaaaaaa-2222-4000-a000-000000000002', 'maya@seenic.test', '{"display_name": "Maya Chen"}', NOW(), NOW(), '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', '$2a$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ012', NOW(), ''),
  ('aaaaaaaa-3333-4000-a000-000000000003', 'jordan@seenic.test', '{"display_name": "Jordan Wells"}', NOW(), NOW(), '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', '$2a$10$abcdefghijklmnopqrstuuABCDEFGHIJKLMNOPQRSTUVWXYZ012', NOW(), '')
ON CONFLICT (id) DO NOTHING;

-- Profiles for test users (trigger may have created them, so upsert)
INSERT INTO public.profiles (id, email, display_name, username, bio, has_completed_onboarding)
VALUES
  ('aaaaaaaa-1111-4000-a000-000000000001', 'alex@seenic.test', 'Alex Rivera', 'alex.r', 'Road trip photographer. Always chasing the next horizon.', true),
  ('aaaaaaaa-2222-4000-a000-000000000002', 'maya@seenic.test', 'Maya Chen', 'maya.explores', 'Sunset collector. Trail runner. View finder.', true),
  ('aaaaaaaa-3333-4000-a000-000000000003', 'jordan@seenic.test', 'Jordan Wells', 'jordan.peaks', 'Mountains > everything. Based in Asheville.', true)
ON CONFLICT (id) DO NOTHING;

-- Now insert scenic posts along the TX → NYC route
INSERT INTO public.posts (author_id, image_url, title, description, location_name, latitude, longitude, coordinates, category_label, category_icon, like_count, comment_count) VALUES

-- TEXAS
('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1531218150217-54595bc2b934?auto=format&fit=crop&w=1200&q=80',
 'White Rock Lake Sunset', 'Golden hour hits different at White Rock. The skyline reflection on a still evening is unmatched.',
 'Dallas, TX', 32.8363, -96.7226, ST_SetSRID(ST_MakePoint(-96.7226, 32.8363), 4326)::geography,
 'Sunset', 'sunset', 89, 7),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1570654621852-9dd25b76b38d?auto=format&fit=crop&w=1200&q=80',
 'Reunion Tower at Dusk', 'The observation deck view right as the city lights come on. Pure Dallas.',
 'Dallas, TX', 32.7757, -96.8089, ST_SetSRID(ST_MakePoint(-96.8089, 32.7757), 4326)::geography,
 'Skyline', 'building.2', 215, 18),

-- ARKANSAS
('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1469474968028-56623f02e42e?auto=format&fit=crop&w=1200&q=80',
 'Ozark Mountain Overlook', 'Pulled off the highway and found this. Three states visible on a clear day.',
 'Ozark, AR', 35.4870, -93.8277, ST_SetSRID(ST_MakePoint(-93.8277, 35.4870), 4326)::geography,
 'Mountain', 'mountain.2', 342, 24),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1433086966358-54859d0ed716?auto=format&fit=crop&w=1200&q=80',
 'Natural Falls State Park', 'A 77-foot waterfall hidden in the Ozark woods. The mist catches the light like nothing else.',
 'Colcord, OK', 36.3615, -94.6932, ST_SetSRID(ST_MakePoint(-94.6932, 36.3615), 4326)::geography,
 'Waterfall', 'humidity', 178, 12),

-- TENNESSEE
('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1501594907352-04cda38ebc29?auto=format&fit=crop&w=1200&q=80',
 'Memphis River Walk', 'The Mississippi at sunset from Beale Street Landing. Blues music drifting from the bars.',
 'Memphis, TN', 35.1372, -90.0560, ST_SetSRID(ST_MakePoint(-90.0560, 35.1372), 4326)::geography,
 'Sunset', 'sunset', 267, 19),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1472396961693-142e6e269027?auto=format&fit=crop&w=1200&q=80',
 'Nashville Skyline from Love Circle', 'The best free view in Nashville. Bring a blanket and stay for the sunset.',
 'Nashville, TN', 36.1489, -86.8072, ST_SetSRID(ST_MakePoint(-86.8072, 36.1489), 4326)::geography,
 'Skyline', 'building.2', 445, 31),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&w=1200&q=80',
 'Smoky Mountain Fog', 'Drove through at 6am. The valleys were filled with clouds. Felt like flying.',
 'Great Smoky Mountains, TN', 35.6532, -83.5070, ST_SetSRID(ST_MakePoint(-83.5070, 35.6532), 4326)::geography,
 'Forest', 'leaf', 612, 42),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1441974231531-c6227db76b6e?auto=format&fit=crop&w=1200&q=80',
 'Clingmans Dome Trail', 'The highest point in Tennessee. On a clear day you can see forever.',
 'Gatlinburg, TN', 35.5629, -83.4985, ST_SetSRID(ST_MakePoint(-83.4985, 35.5629), 4326)::geography,
 'Trail', 'figure.hiking', 387, 28),

-- NORTH CAROLINA / VIRGINIA
('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=80',
 'Blue Ridge Parkway Mile 384', 'Stopped at every overlook. This one made me pull over and just sit for 20 minutes.',
 'Asheville, NC', 35.5951, -82.5515, ST_SetSRID(ST_MakePoint(-82.5515, 35.5951), 4326)::geography,
 'Mountain', 'mountain.2', 891, 67),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&w=1200&q=80',
 'Shenandoah Night Sky', 'Dark sky country. Milky Way visible with naked eye. Worth the detour.',
 'Shenandoah, VA', 38.4755, -78.4535, ST_SetSRID(ST_MakePoint(-78.4535, 38.4755), 4326)::geography,
 'Night Sky', 'sparkles', 534, 38),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1527549993586-dff825b37782?auto=format&fit=crop&w=1200&q=80',
 'Skyline Drive Autumn', 'Peak fall colors on Skyline Drive. Every turn is a postcard.',
 'Shenandoah National Park, VA', 38.5325, -78.3514, ST_SetSRID(ST_MakePoint(-78.3514, 38.5325), 4326)::geography,
 'Landscape', 'mountain.2', 723, 51),

-- MARYLAND / DC
('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=1200&q=80',
 'DC Tidal Basin Sunrise', 'Cherry blossoms and the Jefferson Memorial at dawn. Got there at 5:30am, zero regrets.',
 'Washington, DC', 38.8814, -77.0365, ST_SetSRID(ST_MakePoint(-77.0365, 38.8814), 4326)::geography,
 'Landscape', 'water.waves', 1102, 84),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=1200&q=80',
 'Baltimore Inner Harbor', 'The harbor at blue hour. Federal Hill gives you the whole panorama.',
 'Baltimore, MD', 39.2804, -76.6082, ST_SetSRID(ST_MakePoint(-76.6082, 39.2804), 4326)::geography,
 'Skyline', 'building.2', 198, 14),

-- PENNSYLVANIA
('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1506929562872-bb421503ef21?auto=format&fit=crop&w=1200&q=80',
 'Gettysburg at Dawn', 'The battlefield in morning fog. History feels heavy here. Incredibly peaceful.',
 'Gettysburg, PA', 39.8107, -77.2311, ST_SetSRID(ST_MakePoint(-77.2311, 39.8107), 4326)::geography,
 'Landscape', 'mountain.2', 267, 21),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80',
 'Philadelphia from Art Museum Steps', 'The Rocky steps view. Skyline, river, bridge — all framed perfectly.',
 'Philadelphia, PA', 39.9656, -75.1810, ST_SetSRID(ST_MakePoint(-75.1810, 39.9656), 4326)::geography,
 'Skyline', 'building.2', 356, 25),

-- NEW JERSEY
('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1534430480872-3498386e7856?auto=format&fit=crop&w=1200&q=80',
 'Delaware Water Gap', 'The gap between the ridges with the river below. Appalachian Trail runs right through here.',
 'Delaware Water Gap, NJ', 40.9670, -75.1240, ST_SetSRID(ST_MakePoint(-75.1240, 40.9670), 4326)::geography,
 'Mountain', 'mountain.2', 289, 19),

-- NEW YORK
('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1534430480872-3498386e7856?auto=format&fit=crop&w=1200&q=80',
 'Hudson Valley Overlook', 'Fall colors along the Hudson. The river cuts through the hills like glass.',
 'Bear Mountain, NY', 41.3126, -73.9888, ST_SetSRID(ST_MakePoint(-73.9888, 41.3126), 4326)::geography,
 'Landscape', 'mountain.2', 412, 29),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1496442226666-8d4d0e62e6e9?auto=format&fit=crop&w=1200&q=80',
 'Manhattan from Brooklyn Bridge', 'Walking across at golden hour. The skyline grows with every step.',
 'New York, NY', 40.7061, -73.9969, ST_SetSRID(ST_MakePoint(-73.9969, 40.7061), 4326)::geography,
 'Skyline', 'building.2', 1547, 112),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1518391846015-55a9cc003b25?auto=format&fit=crop&w=1200&q=80',
 'Central Park from Top of the Rock', 'The park is an emerald rectangle surrounded by steel and glass. Unreal from up here.',
 'New York, NY', 40.7587, -73.9787, ST_SetSRID(ST_MakePoint(-73.9787, 40.7587), 4326)::geography,
 'Skyline', 'building.2', 2103, 156),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1500916434205-0c77489c6cf7?auto=format&fit=crop&w=1200&q=80',
 'Statue of Liberty Sunset', 'Ferry ride at golden hour. Lady Liberty glowing orange against the purple sky.',
 'New York, NY', 40.6892, -74.0445, ST_SetSRID(ST_MakePoint(-74.0445, 40.6892), 4326)::geography,
 'Sunset', 'sunset', 1876, 98);
