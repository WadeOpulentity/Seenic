-- More scenics between Dallas TX and New York City
-- Fills in gaps along I-30/I-40/I-81/I-78 corridor

INSERT INTO public.posts (author_id, image_url, title, description, location_name, latitude, longitude, coordinates, category_label, category_icon, like_count, comment_count) VALUES

-- TEXAS (more around DFW)
('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1477346611705-65d1883cee1e?auto=format&fit=crop&w=1200&q=80',
 'Trinity River Greenbelt', 'Miles of trails right through the city. Best at sunrise when the herons are out.',
 'Fort Worth, TX', 32.7555, -97.3308, ST_SetSRID(ST_MakePoint(-97.3308, 32.7555), 4326)::geography,
 'Trail', 'figure.hiking', 134, 9),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1504701954957-2010ec3bcec1?auto=format&fit=crop&w=1200&q=80',
 'Texoma Sunset', 'Lake Texoma where Texas meets Oklahoma. The water turns gold at dusk.',
 'Denison, TX', 33.7558, -96.5367, ST_SetSRID(ST_MakePoint(-96.5367, 33.7558), 4326)::geography,
 'Sunset', 'sunset', 201, 15),

-- OKLAHOMA
('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1500534623283-e37e3e05e451?auto=format&fit=crop&w=1200&q=80',
 'Turner Falls', 'Oklahoma''s tallest waterfall. The swimming hole at the bottom is perfect on a hot day.',
 'Davis, OK', 34.4254, -97.1461, ST_SetSRID(ST_MakePoint(-97.1461, 34.4254), 4326)::geography,
 'Waterfall', 'humidity', 445, 33),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1490682143684-14369e18dce8?auto=format&fit=crop&w=1200&q=80',
 'Wichita Mountains Dawn', 'Bison roaming at sunrise. Not what you expect in Oklahoma.',
 'Lawton, OK', 34.7648, -98.6852, ST_SetSRID(ST_MakePoint(-98.6852, 34.7648), 4326)::geography,
 'Mountain', 'mountain.2', 312, 22),

-- ARKANSAS (more)
('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1518173946687-d1e0dbe2e1c6?auto=format&fit=crop&w=1200&q=80',
 'Whitaker Point', 'The most photographed spot in Arkansas. Hawksbill Crag hanging over the valley.',
 'Ponca, AR', 35.9531, -93.3544, ST_SetSRID(ST_MakePoint(-93.3544, 35.9531), 4326)::geography,
 'Mountain', 'mountain.2', 678, 47),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1444930694458-01babf71870c?auto=format&fit=crop&w=1200&q=80',
 'Hot Springs Mountain Tower', 'See five states from the top. The whole national park spreads below you.',
 'Hot Springs, AR', 34.5217, -93.0424, ST_SetSRID(ST_MakePoint(-93.0424, 34.5217), 4326)::geography,
 'Landscape', 'mountain.2', 234, 18),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1470252649378-9c29740c9fa8?auto=format&fit=crop&w=1200&q=80',
 'Buffalo River Bluffs', 'America''s first national river. The bluffs at Steel Creek are unreal.',
 'Ponca, AR', 36.0389, -93.3516, ST_SetSRID(ST_MakePoint(-93.3516, 36.0389), 4326)::geography,
 'Landscape', 'water.waves', 523, 38),

-- TENNESSEE (more)
('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?auto=format&fit=crop&w=1200&q=80',
 'Lookout Mountain', 'See seven states from Rock City. The view from Lover''s Leap is vertigo-inducing.',
 'Chattanooga, TN', 35.0104, -85.3495, ST_SetSRID(ST_MakePoint(-85.3495, 35.0104), 4326)::geography,
 'Mountain', 'mountain.2', 567, 41),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1508739773434-c26b3d09e071?auto=format&fit=crop&w=1200&q=80',
 'Radnor Lake Reflections', 'Nashville''s secret nature preserve. Glass-still water at dawn.',
 'Nashville, TN', 36.0635, -86.8084, ST_SetSRID(ST_MakePoint(-86.8084, 36.0635), 4326)::geography,
 'Landscape', 'water.waves', 298, 21),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1518098268026-4e89f1a2cd8e?auto=format&fit=crop&w=1200&q=80',
 'Cades Cove Loop', 'Elk and deer in the misty meadows. The 11-mile loop road at dawn is magical.',
 'Townsend, TN', 35.5958, -83.8476, ST_SetSRID(ST_MakePoint(-83.8476, 35.5958), 4326)::geography,
 'Forest', 'leaf', 445, 32),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1542831371-d531d36971e6?auto=format&fit=crop&w=1200&q=80',
 'Fall Creek Falls', 'The tallest free-fall waterfall in the eastern US. 256 feet of pure drop.',
 'Spencer, TN', 35.6630, -85.3518, ST_SetSRID(ST_MakePoint(-85.3518, 35.6630), 4326)::geography,
 'Waterfall', 'humidity', 389, 27),

-- NORTH CAROLINA (more)
('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1505765050516-f72dcac9c60e?auto=format&fit=crop&w=1200&q=80',
 'Max Patch Bald', 'A grassy mountaintop on the Appalachian Trail. 360-degree views. Bring a blanket.',
 'Hot Springs, NC', 35.7962, -82.9571, ST_SetSRID(ST_MakePoint(-82.9571, 35.7962), 4326)::geography,
 'Mountain', 'mountain.2', 892, 64),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1504567961542-e24d9439a724?auto=format&fit=crop&w=1200&q=80',
 'Chimney Rock', 'The view from the top over Lake Lure. You''ve seen it in movies but real life hits different.',
 'Chimney Rock, NC', 35.4390, -82.2468, ST_SetSRID(ST_MakePoint(-82.2468, 35.4390), 4326)::geography,
 'Mountain', 'mountain.2', 534, 39),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1500964757637-c85e8a162699?auto=format&fit=crop&w=1200&q=80',
 'Pisgah Sunrise', 'Drove up before dawn. Watched the sun paint the Blue Ridge gold.',
 'Brevard, NC', 35.2504, -82.6740, ST_SetSRID(ST_MakePoint(-82.6740, 35.2504), 4326)::geography,
 'Sunset', 'sunset', 756, 52),

-- VIRGINIA (more)
('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1502082553048-f009c37129b9?auto=format&fit=crop&w=1200&q=80',
 'Natural Bridge', 'A 215-foot limestone arch. George Washington carved his initials on it.',
 'Natural Bridge, VA', 37.6284, -79.5437, ST_SetSRID(ST_MakePoint(-79.5437, 37.6284), 4326)::geography,
 'Landscape', 'mountain.2', 423, 30),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1476514525535-07fb3b4ae5f1?auto=format&fit=crop&w=1200&q=80',
 'Blue Ridge Tunnel', 'Walk through the old Crozet Tunnel. Half a mile of darkness then light.',
 'Crozet, VA', 38.0385, -78.7997, ST_SetSRID(ST_MakePoint(-78.7997, 38.0385), 4326)::geography,
 'Trail', 'figure.hiking', 287, 19),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1200&q=80',
 'McAfee Knob', 'The most Instagrammed spot on the entire Appalachian Trail. That ledge.',
 'Salem, VA', 37.3925, -80.0367, ST_SetSRID(ST_MakePoint(-80.0367, 37.3925), 4326)::geography,
 'Mountain', 'mountain.2', 1245, 91),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1540206395-68808572332f?auto=format&fit=crop&w=1200&q=80',
 'Luray Caverns Vista', 'The valley view from above the caverns. Rolling farmland in every direction.',
 'Luray, VA', 38.6635, -78.4847, ST_SetSRID(ST_MakePoint(-78.4847, 38.6635), 4326)::geography,
 'Landscape', 'mountain.2', 345, 24),

-- WEST VIRGINIA
('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1517483000871-1dbf64a6e1c6?auto=format&fit=crop&w=1200&q=80',
 'New River Gorge Bridge', 'The longest steel arch bridge in the western hemisphere. The gorge below is insane.',
 'Fayetteville, WV', 38.0709, -81.0818, ST_SetSRID(ST_MakePoint(-81.0818, 38.0709), 4326)::geography,
 'Landscape', 'mountain.2', 678, 48),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1504870712474-3df7e5040e09?auto=format&fit=crop&w=1200&q=80',
 'Seneca Rocks', 'A 900-foot fin of rock jutting straight up. Climbers on the face look like ants.',
 'Seneca Rocks, WV', 38.8344, -79.3684, ST_SetSRID(ST_MakePoint(-79.3684, 38.8344), 4326)::geography,
 'Mountain', 'mountain.2', 412, 29),

-- MARYLAND (more)
('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1507400492013-162706c8c05e?auto=format&fit=crop&w=1200&q=80',
 'Annapolis Harbor Sunset', 'Sailboats silhouetted against a pink sky. The Naval Academy dome glowing.',
 'Annapolis, MD', 38.9784, -76.4922, ST_SetSRID(ST_MakePoint(-76.4922, 38.9784), 4326)::geography,
 'Sunset', 'sunset', 367, 26),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1517483000871-1dbf64a6e1c6?auto=format&fit=crop&w=1200&q=80',
 'Catoctin Mountain Overlook', 'Where Camp David is. The fall colors here are absolutely unreal.',
 'Thurmont, MD', 39.6484, -77.4414, ST_SetSRID(ST_MakePoint(-77.4414, 39.6484), 4326)::geography,
 'Forest', 'leaf', 234, 17),

-- PENNSYLVANIA (more)
('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1501594907352-04cda38ebc29?auto=format&fit=crop&w=1200&q=80',
 'Ricketts Glen Falls Trail', '21 waterfalls on one trail. Every turn is another one. Bring waterproof shoes.',
 'Benton, PA', 41.3261, -76.2864, ST_SetSRID(ST_MakePoint(-76.2864, 41.3261), 4326)::geography,
 'Waterfall', 'humidity', 567, 41),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1473448912268-2022ce9509d8?auto=format&fit=crop&w=1200&q=80',
 'Pine Creek Gorge', 'The Grand Canyon of Pennsylvania. Not kidding. 1,000 feet deep.',
 'Wellsboro, PA', 41.6952, -77.4493, ST_SetSRID(ST_MakePoint(-77.4493, 41.6952), 4326)::geography,
 'Mountain', 'mountain.2', 445, 32),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1504198453319-5ce911bafcde?auto=format&fit=crop&w=1200&q=80',
 'Lehigh Gorge Railroad View', 'Old railroad tracks along the river. The fall foliage tunnel is magic.',
 'Jim Thorpe, PA', 40.8762, -75.7322, ST_SetSRID(ST_MakePoint(-75.7322, 40.8762), 4326)::geography,
 'Trail', 'figure.hiking', 312, 22),

-- NEW JERSEY (more)
('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=1200&q=80',
 'High Point Monument', 'Highest point in New Jersey. NYC skyline visible on clear days.',
 'Sussex, NJ', 41.3207, -74.6618, ST_SetSRID(ST_MakePoint(-74.6618, 41.3207), 4326)::geography,
 'Mountain', 'mountain.2', 289, 20),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1469474968028-56623f02e42e?auto=format&fit=crop&w=1200&q=80',
 'Palisades Interstate Park', 'The Hudson River cliffs. Manhattan across the water looking like a painting.',
 'Alpine, NJ', 40.9557, -73.9248, ST_SetSRID(ST_MakePoint(-73.9248, 40.9557), 4326)::geography,
 'Skyline', 'building.2', 534, 38),

-- NEW YORK (more)
('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1534430480872-3498386e7856?auto=format&fit=crop&w=1200&q=80',
 'Storm King Art Center', 'Massive sculptures in the Hudson Valley hills. Art meets nature.',
 'New Windsor, NY', 41.4270, -74.0560, ST_SetSRID(ST_MakePoint(-74.0560, 41.4270), 4326)::geography,
 'Landscape', 'mountain.2', 345, 25),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1485871981521-5b1fd3805eee?auto=format&fit=crop&w=1200&q=80',
 'DUMBO Manhattan View', 'The Brooklyn Bridge framing the Empire State Building. The classic shot.',
 'Brooklyn, NY', 40.7033, -73.9896, ST_SetSRID(ST_MakePoint(-73.9896, 40.7033), 4326)::geography,
 'Skyline', 'building.2', 1823, 134),

('aaaaaaaa-3333-4000-a000-000000000003',
 'https://images.unsplash.com/photo-1490644658840-debd715d8dc1?auto=format&fit=crop&w=1200&q=80',
 'The Vessel at Hudson Yards', 'Honeycomb staircase to the sky. The views from the top levels are wild.',
 'New York, NY', 40.7536, -74.0022, ST_SetSRID(ST_MakePoint(-74.0022, 40.7536), 4326)::geography,
 'Skyline', 'building.2', 987, 72),

('aaaaaaaa-1111-4000-a000-000000000001',
 'https://images.unsplash.com/photo-1522083165195-3424ed129620?auto=format&fit=crop&w=1200&q=80',
 'Washington Square Park', 'The arch at golden hour. Street performers, chess players, NYU students.',
 'New York, NY', 40.7308, -73.9973, ST_SetSRID(ST_MakePoint(-73.9973, 40.7308), 4326)::geography,
 'Skyline', 'building.2', 654, 47),

('aaaaaaaa-2222-4000-a000-000000000002',
 'https://images.unsplash.com/photo-1480714378408-67cf0d13bc1b?auto=format&fit=crop&w=1200&q=80',
 'Rooftop Sunset Midtown', 'Found a rooftop bar with this view. The city turning orange is something else.',
 'New York, NY', 40.7549, -73.9840, ST_SetSRID(ST_MakePoint(-73.9840, 40.7549), 4326)::geography,
 'Sunset', 'sunset', 1456, 103);
