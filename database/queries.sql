-- HotelBooker queries.
-- Run after schema.sql and data.sql.
--
-- The fixed values (city, dates, user_id, etc.) are examples that use the rows
-- in data.sql. Each one is marked with "-- request:", which names the value
-- the app would take from the user's request.


-- ============================================================
-- 1. Available rooms by destination, dates and number of guests
--    (requirements 3, 8 and 10). Rooms with an overlapping active
--    booking are excluded (rule 11).
-- ============================================================
SELECT h.hotel_id,
       h.hotel_name,
       h.city,
       r.room_id,
       r.room_type,
       r.capacity,
       r.price
FROM hotels h
JOIN rooms r ON r.hotel_id = h.hotel_id
WHERE h.city = 'San Juan'                          -- request: destination
  AND r.capacity >= 2                              -- request: number of guests
  AND r.room_status = 'available'
  AND NOT EXISTS (
        SELECT 1
        FROM bookings b
        WHERE b.room_id = r.room_id
          AND b.booking_status IN ('pending', 'confirmed')
          AND b.check_in_date  < '2026-12-12'      -- request: check-out date
          AND b.check_out_date > '2026-12-11'      -- request: check-in date
      )
ORDER BY r.price;


-- ============================================================
-- 2. Hotels in a price range with a minimum rating (requirements 4 and 5).
--    The rating is the average of the hotel's reviews.
-- ============================================================
SELECT h.hotel_id,
       h.hotel_name,
       h.city,
       MIN(r.price)                  AS starting_price,
       ROUND(AVG(rv.rating), 1)      AS average_rating
FROM hotels h
JOIN rooms r        ON r.hotel_id  = h.hotel_id
LEFT JOIN reviews rv ON rv.hotel_id = h.hotel_id
WHERE r.price BETWEEN 100 AND 300                  -- request: minimum and maximum price
GROUP BY h.hotel_id, h.hotel_name, h.city
HAVING AVG(rv.rating) >= 4                         -- request: minimum rating
ORDER BY average_rating DESC;


-- ============================================================
-- 3. Hotels that offer ALL the selected amenities.
--    HAVING compares the number of matches with the number requested.
-- ============================================================
SELECT h.hotel_id,
       h.hotel_name,
       h.city
FROM hotels h
JOIN hotel_amenities ha ON ha.hotel_id   = h.hotel_id
JOIN amenities a        ON a.amenity_id  = ha.amenity_id
WHERE a.amenity_name IN ('Wifi', 'Piscina')        -- request: selected amenities
GROUP BY h.hotel_id, h.hotel_name, h.city
HAVING COUNT(DISTINCT a.amenity_id) = 2;           -- request: number of selected amenities


-- ============================================================
-- 4. Hotel details with its list of amenities (requirement 6).
-- ============================================================
SELECT h.hotel_name,
       h.city,
       h.address,
       h.description,
       GROUP_CONCAT(a.amenity_name, ', ') AS amenities
FROM hotels h
LEFT JOIN hotel_amenities ha ON ha.hotel_id  = h.hotel_id
LEFT JOIN amenities a        ON a.amenity_id = ha.amenity_id
WHERE h.hotel_id = 1                               -- request: selected hotel
GROUP BY h.hotel_id;


-- ============================================================
-- 5. Rooms of a hotel.
-- ============================================================
SELECT room_id,
       room_type,
       capacity,
       size,
       price,
       room_status
FROM rooms
WHERE hotel_id = 1                                 -- request: selected hotel
ORDER BY price;


-- ============================================================
-- 6. A user's favorite hotels (requirement 7).
-- ============================================================
SELECT h.hotel_id,
       h.hotel_name,
       h.city,
       f.created_at AS saved_at
FROM favorites f
JOIN hotels h ON h.hotel_id = f.hotel_id
WHERE f.user_id = 1                                -- request: signed-in user
ORDER BY f.created_at DESC;


-- ============================================================
-- 7. Save and remove a favorite.
--    INSERT OR IGNORE avoids an error if the hotel is already saved (rule 14).
-- ============================================================
INSERT OR IGNORE INTO favorites (user_id, hotel_id)
VALUES (1,                                         -- request: user
        2);                                        -- request: hotel to save

DELETE FROM favorites
WHERE user_id  = 1                                 -- request: user
  AND hotel_id = 2;                                -- request: hotel to remove


-- ============================================================
-- 8. Create a booking with its payment (requirements 9, 11 and 12).
--    Runs in one transaction: if any step fails, nothing is saved.
--    The triggers check capacity, overlap and the payment amount.
-- ============================================================
BEGIN TRANSACTION;

INSERT INTO bookings (
    user_id, room_id, check_in_date, check_out_date,
    number_of_guests, total_nights, total_price, booking_status, confirmation_number
) VALUES (
    1,                                             -- request: user
    2,                                             -- request: selected room
    '2027-01-05',                                  -- request: check-in date
    '2027-01-08',                                  -- request: check-out date
    2,                                             -- request: number of guests
    3,                                             -- calculated: nights between the dates
    867,                                           -- calculated: price (289) x nights (3)
    'pending',
    'HB-DEMO-009'                                  -- generated by the app
);

INSERT INTO payments (
    booking_id, cardholder_name, card_last_four, payment_method,
    payment_amount, payment_status
) VALUES (
    last_insert_rowid(),                           -- the booking just created
    'Demo Traveler',                               -- request: cardholder name
    '4242',                                        -- request: last 4 card digits
    'Demo card',                                   -- request: payment method
    867,                                           -- equals total_price (rule 18)
    'approved'
);

UPDATE bookings
SET booking_status = 'confirmed'
WHERE confirmation_number = 'HB-DEMO-009';         -- the booking just created

COMMIT;


-- ============================================================
-- 9. A user's booking history (requirement 14).
-- ============================================================
SELECT b.confirmation_number,
       h.hotel_name,
       r.room_type,
       b.check_in_date,
       b.check_out_date,
       b.number_of_guests,
       b.total_price,
       b.booking_status,
       p.payment_status
FROM bookings b
JOIN rooms r      ON r.room_id    = b.room_id
JOIN hotels h     ON h.hotel_id   = r.hotel_id
LEFT JOIN payments p ON p.booking_id = b.booking_id
WHERE b.user_id = 1                                -- request: signed-in user
ORDER BY b.check_in_date DESC;


-- ============================================================
-- 10. Cancel a booking.
--     The row is not deleted, only its status changes (rule 27).
--     Once 'canceled' it no longer blocks those dates (rule 12).
-- ============================================================
UPDATE bookings
SET booking_status = 'canceled'
WHERE confirmation_number = 'HB-DEMO-001'          -- request: booking to cancel
  AND user_id = 1                                  -- request: user (can only cancel their own)
  AND booking_status IN ('pending', 'confirmed');


-- ============================================================
-- 11. Write a review (requirement 13).
--     The trigger rejects it if the user has no completed stay at that hotel.
-- ============================================================
INSERT INTO reviews (user_id, hotel_id, rating, comment)
VALUES (1,                                         -- request: user
        3,                                         -- request: hotel
        4,                                         -- request: rating (1 to 5)
        'Good location and quick service.');       -- request: comment


-- ============================================================
-- 12. Reviews of a hotel, newest first.
-- ============================================================
SELECT u.full_name,
       rv.rating,
       rv.comment,
       rv.created_at
FROM reviews rv
JOIN users u ON u.user_id = rv.user_id
WHERE rv.hotel_id = 1                              -- request: selected hotel
ORDER BY rv.created_at DESC, rv.review_id DESC;


-- ============================================================
-- 13. Average rating and number of reviews per hotel.
-- ============================================================
SELECT h.hotel_name,
       ROUND(AVG(rv.rating), 1) AS average_rating,
       COUNT(rv.review_id)      AS review_count
FROM hotels h
LEFT JOIN reviews rv ON rv.hotel_id = h.hotel_id
GROUP BY h.hotel_id, h.hotel_name
ORDER BY average_rating DESC;


-- ============================================================
-- 14. Approved payments in a date range.
-- ============================================================
SELECT p.payment_id,
       b.confirmation_number,
       p.cardholder_name,
       p.payment_amount,
       p.payment_date
FROM payments p
JOIN bookings b ON b.booking_id = p.booking_id
WHERE p.payment_status = 'approved'
  AND p.payment_date BETWEEN '2026-01-01' AND '2027-12-31'   -- request: date range
ORDER BY p.payment_date;
