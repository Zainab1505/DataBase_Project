-- Phase 6: Sample Data Script (PostgreSQL)

-- 1. User_Account (50 rows: 4 Admins, 46 Riders)
INSERT INTO User_Account (first_name, last_name, role, account_status, created_at)
SELECT
    (ARRAY[
        'Bilal','Ayesha','Hamza','Zainab','Usman','Hira','Tariq','Sana','Faisal','Mahnoor',
        'Kamran','Nadia','Salman','Rabia','Danish','Mariam','Waqas','Mehwish','Arslan','Anam',
        'Saad','Iqra','Junaid','Khadija','Adnan','Tooba','Shahid','Amina','Zohaib','Laiba',
        'Imran','Nimra','Farhan','Sadia','Noman','Malaika','Rizwan','Hafsa','Yasir','Maham',
        'Asad','Bisma','Haris','Eman','Sohail','Kinza','Adeel','Rumaisa','Taimoor','Zoya'
    ])[g],
    (ARRAY[
        'Khan','Malik','Butt','Cheema','Chaudhry','Raza','Gill','Tariq','Mirza','Qureshi',
        'Sheikh','Hashmi','Bhatti','Jutt','Abbasi','Farooq','Siddiqui','Akhtar','Naeem','Baig',
        'Chohan','Gondal','Saeed','Mahmood','Kiani','Awan','Rana','Chaudhary','Zafar','Khokhar',
        'Mughal','Ansari','Dar','Shafiq','Irfan','Javed','Nadeem','Hussain','Saleem','Kareem',
        'Rehman','Azhar','Yousaf','Mansoor','Tahir','Waheed','Noor','Rauf','Sajid','Munir'
    ])[g],
    CASE WHEN g <= 4 THEN 'Admin' ELSE 'User' END,
    CASE WHEN g IN (12, 27, 41) THEN 'Inactive' ELSE 'Active' END,
    TIMESTAMP '2026-08-01 09:00:00' + ((g * 2) || ' days')::INTERVAL
FROM generate_series(1, 50) AS g;

-- 2. Admin (4 rows)
INSERT INTO Admin (account_id)
SELECT account_id FROM User_Account WHERE role = 'Admin';

-- 3. Account_Contact (55 rows: 50 Emails + 5 Phones)
INSERT INTO Account_Contact (account_id, contact_type, contact_value)
SELECT
    g,
    'Email',
    lower((SELECT first_name FROM User_Account u WHERE u.account_id = g)) || '.' ||
    lower((SELECT last_name FROM User_Account u WHERE u.account_id = g)) || g || '@lahore-ebike.pk'
FROM generate_series(1, 50) AS g;

INSERT INTO Account_Contact (account_id, contact_type, contact_value)
SELECT
    g,
    'Phone',
    '+92-3' || LPAD((10 + (g % 35))::TEXT, 2, '0') || '-' || LPAD((1000000 + g * 1379)::TEXT, 7, '0')
FROM generate_series(1, 5) AS g;

-- 4. Charging_Station (8 rows across Lahore areas and suburbs)
INSERT INTO Charging_Station (station_name, area, city, address_line, station_status, created_at) VALUES
('Mall Road EV Hub', 'Mall Road', 'Lahore', 'Shahrah-e-Quaid-e-Azam, near GPO', 'Open', '2026-08-05 10:00:00'),
('DHA Phase 5 Charge Point', 'DHA', 'Lahore', 'Sector C Commercial Market', 'Open', '2026-08-06 11:00:00'),
('Cantt Cavalry Scooty Dock', 'Cantt', 'Lahore', 'Cavalry Ground Main Blvd', 'Open', '2026-08-07 12:00:00'),
('Model Town Link Hub', 'Model Town/Garden Town', 'Lahore', 'Model Town Link Road', 'Open', '2026-08-08 09:30:00'),
('Garden Town Liberty Feeder', 'Model Town/Garden Town', 'Lahore', 'Garden Town Service Lane', 'Open', '2026-08-10 14:00:00'),
('Raiwind Road Suburb Station', 'Suburbs/Other', 'Lahore', 'Main Raiwind Road near Thokar', 'Open', '2026-08-12 08:30:00'),
('Bedian Road Outskirts Hub', 'Suburbs/Other', 'Lahore', 'Bedian Road Sector B', 'Open', '2026-08-15 10:15:00'),
('DHA Phase 8 Night Bay', 'DHA', 'Lahore', 'Sector Y Commercial', 'Closed', '2026-08-18 16:00:00');

-- 5. Station_Schedule (56 rows: 8 stations x 7 weekdays)
INSERT INTO Station_Schedule (station_id, day_of_week, opening_time, closing_time, is_closed)
SELECT
    s.station_id,
    d.dow,
    CASE WHEN s.station_id = 7 AND d.dow = 0 THEN NULL ELSE TIME '07:00:00' END,
    CASE WHEN s.station_id = 7 AND d.dow = 0 THEN NULL ELSE TIME '23:00:00' END,
    CASE WHEN s.station_id = 7 AND d.dow = 0 THEN TRUE ELSE FALSE END
FROM Charging_Station s
CROSS JOIN generate_series(0, 6) AS d(dow);

-- 6. Connector_Type (4 rows)
INSERT INTO Connector_Type (type_name, description) VALUES
('3-Pin Domestic', 'Standard 220V 3-pin socket for commuter e-bikes and scooties'),
('Type-2 AC', 'AC charging plug for electric scooters and light EVs'),
('GB/T Slow', 'Standard slow charging connector for e-bikes'),
('Battery Swap Bay', 'Assisted charging bay for modular e-bike batteries');

-- 7. Charging_Port (36 rows: 4 to 5 ports per station)
INSERT INTO Charging_Port (station_id, connector_type_id, port_number, port_status)
SELECT
    s.station_id,
    ((s.station_id + p.p_num) % 4) + 1,
    'P-' || LPAD(p.p_num::TEXT, 2, '0'),
    CASE
        WHEN s.station_id = 8 THEN 'Reserved'
        WHEN p.p_num = 4 AND s.station_id IN (2, 4) THEN 'Maintenance'
        WHEN p.p_num = 2 AND s.station_id IN (1, 3) THEN 'Occupied'
        ELSE 'Available'
    END
FROM Charging_Station s
CROSS JOIN generate_series(1, 5) AS p(p_num)
WHERE NOT (s.station_id >= 5 AND p.p_num = 5);

-- 8. Pricing_Rate (3 rows)
INSERT INTO Pricing_Rate (rate_per_kwh, effective_from, effective_to) VALUES
(42.00, '2026-08-01 00:00:00', '2026-09-30 23:59:59'),
(48.00, '2026-10-01 00:00:00', '2026-11-15 23:59:59'),
(55.00, '2026-11-16 00:00:00', NULL);

-- 9. Booking (120 rows)
INSERT INTO Booking (account_id, port_id, start_time, end_time, booking_status, cancellation_time, created_at)
SELECT
    5 + (g % 46),
    1 + (g % 30),
    TIMESTAMP '2026-09-01 08:00:00' + ((g * 6) || ' hours')::INTERVAL,
    TIMESTAMP '2026-09-01 09:30:00' + ((g * 6) || ' hours')::INTERVAL,
    CASE
        WHEN g % 10 = 0 THEN 'Cancelled'
        WHEN g % 9 = 0 THEN 'No_Show'
        WHEN g <= 95 THEN 'Completed'
        ELSE 'Confirmed'
    END,
    CASE
        WHEN g % 10 = 0 THEN TIMESTAMP '2026-09-01 07:15:00' + ((g * 6) || ' hours')::INTERVAL
        ELSE NULL
    END,
    TIMESTAMP '2026-08-31 18:00:00' + ((g * 6) || ' hours')::INTERVAL
FROM generate_series(1, 120) AS g;

-- 10. Charging_Session (500 rows - largest table)
INSERT INTO Charging_Session (
    account_id, port_id, booking_id, rate_id,
    start_time, end_time, kwh_used, session_status, total_bill
)
SELECT
    5 + (s % 46),
    1 + (s % 30),
    CASE WHEN s <= 85 THEN s ELSE NULL END,
    CASE
        WHEN TIMESTAMP '2026-09-01 08:10:00' + ((s * 4) || ' hours')::INTERVAL < '2026-10-01 00:00:00' THEN 1
        WHEN TIMESTAMP '2026-09-01 08:10:00' + ((s * 4) || ' hours')::INTERVAL < '2026-11-16 00:00:00' THEN 2
        ELSE 3
    END,
    TIMESTAMP '2026-09-01 08:10:00' + ((s * 4) || ' hours')::INTERVAL,
    CASE
        WHEN s = 500 THEN NULL
        ELSE TIMESTAMP '2026-09-01 08:10:00' + ((s * 4) || ' hours')::INTERVAL +
             ((30 + (s % 90)) || ' minutes')::INTERVAL
    END,
    CASE
        WHEN s = 500 THEN 0.000
        ELSE ROUND((1.200 + ((s % 25) * 0.250))::NUMERIC, 3)
    END,
    CASE WHEN s = 500 THEN 'In_Progress' ELSE 'Completed' END,
    CASE
        WHEN s = 500 THEN NULL
        ELSE ROUND(
            (ROUND((1.200 + ((s % 25) * 0.250))::NUMERIC, 3) *
             CASE
                 WHEN TIMESTAMP '2026-09-01 08:10:00' + ((s * 4) || ' hours')::INTERVAL < '2026-10-01 00:00:00' THEN 42.00
                 WHEN TIMESTAMP '2026-09-01 08:10:00' + ((s * 4) || ' hours')::INTERVAL < '2026-11-16 00:00:00' THEN 48.00
                 ELSE 55.00
             END)::NUMERIC,
            2
        )
    END
FROM generate_series(1, 500) AS s;

-- 11. Payment (499 rows)
INSERT INTO Payment (session_id, amount, payment_method, payment_datetime, payment_status)
SELECT
    cs.session_id,
    cs.total_bill,
    (ARRAY['Cash', 'Card', 'Online'])[((cs.session_id - 1) % 3) + 1],
    CASE
        WHEN cs.session_id % 12 = 0 THEN NULL
        ELSE cs.end_time + INTERVAL '5 minutes'
    END,
    CASE
        WHEN cs.session_id % 18 = 0 THEN 'Failed'
        WHEN cs.session_id % 12 = 0 THEN 'Pending'
        WHEN cs.session_id % 35 = 0 THEN 'Refunded'
        ELSE 'Paid'
    END
FROM Charging_Session cs
WHERE cs.session_status = 'Completed';

-- 12. Maintenance_Log (6 rows)
INSERT INTO Maintenance_Log (port_id, admin_id, problem_note, reported_at, resolved_at) VALUES
(9,  1, 'Loose 3-pin socket housing reported by rider',          '2026-11-10 11:20:00', NULL),
(19, 2, 'Breaker tripped during evening peak load',              '2026-11-12 18:40:00', NULL),
(3,  1, 'Cable strain relief replaced at Mall Road hub',         '2026-10-15 09:10:00', '2026-10-15 14:30:00'),
(14, 3, 'Indicator LED fault repaired',                          '2026-10-22 15:00:00', '2026-10-23 10:00:00'),
(21, 4, 'Socket contacts cleaned and tested',                    '2026-11-01 13:15:00', '2026-11-01 16:45:00'),
(27, 2, 'Surge protector module replaced',                       '2026-11-05 08:50:00', '2026-11-05 17:10:00');
