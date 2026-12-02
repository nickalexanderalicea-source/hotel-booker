-- Datos de prueba para HotelBooker.
-- Ejecutar después de schema.sql.
-- El orden importa: las reservas se crean como 'pending', después se registra
-- el pago y solo entonces se cambian a 'confirmed' o 'completed' (regla 17).

PRAGMA foreign_keys = ON;
BEGIN TRANSACTION;

INSERT INTO users (
    user_id, full_name, email, password_hash, phone_number
) VALUES
    (1, 'Demo Traveler', 'traveler@example.test', 'demo-hash-1', '787-555-0101'),
    (2, 'Demo Reviewer', 'reviewer@example.test', 'demo-hash-2', '787-555-0102');

INSERT INTO hotels (
    hotel_id, hotel_name, city, state, country, address, description
) VALUES
    (1, 'Gran Hotel Paradise', 'San Juan', 'Puerto Rico', 'Puerto Rico',
     '1 Demo Beach Road', 'Demonstration property in San Juan.'),
    (2, 'Tropical Beach Resort', 'Dorado', 'Puerto Rico', 'Puerto Rico',
     '2 Demo Shore Road', 'Demonstration resort in Dorado.'),
    (3, 'City Center Hotel', 'Ponce', 'Puerto Rico', 'Puerto Rico',
     '3 Demo Plaza Road', 'Demonstration property in Ponce.');

INSERT INTO rooms (
    room_id, hotel_id, room_type, capacity, size, price, room_status
) VALUES
    (1, 1, 'Standard Room', 2, 25, 189, 'available'),
    (2, 1, 'Deluxe Suite', 3, 45, 289, 'available'),
    (3, 1, 'Presidential Suite', 4, 80, 489, 'available'),
    (4, 2, 'Garden View Room', 2, 30, 159, 'available'),
    (5, 2, 'Ocean View Room', 2, 35, 229, 'available'),
    (6, 3, 'Double Room', 2, 22, 129, 'available');

INSERT INTO amenities (amenity_id, amenity_name) VALUES
    (1, 'Wifi'),
    (2, 'Piscina'),
    (3, 'Estacionamiento'),
    (4, 'Gimnasio'),
    (5, 'Restaurante'),
    (6, 'Playa privada'),
    (7, 'Spa'),
    (8, 'Bar'),
    (9, 'Desayuno incluido'),
    (10, 'Business center');

INSERT INTO hotel_amenities (hotel_id, amenity_id) VALUES
    (1, 1), (1, 2), (1, 3), (1, 4), (1, 5),
    (2, 1), (2, 2), (2, 6), (2, 7), (2, 8),
    (3, 1), (3, 3), (3, 9), (3, 10);

INSERT INTO favorites (user_id, hotel_id) VALUES
    (1, 1);

-- total_nights es obligatorio y debe ser igual a check_out_date - check_in_date.
-- total_price = price de la habitación x total_nights.
INSERT INTO bookings (
    booking_id, user_id, room_id, check_in_date, check_out_date,
    number_of_guests, total_nights, total_price, booking_status, confirmation_number
) VALUES
    (1, 1, 1, '2026-12-10', '2026-12-13', 2, 3, 567, 'pending', 'HB-DEMO-001'),
    (2, 2, 1, '2026-10-01', '2026-10-03', 2, 2, 378, 'pending', 'HB-DEMO-002'),
    (3, 1, 6, '2026-11-10', '2026-11-12', 2, 2, 258, 'pending', 'HB-DEMO-003'),
    (4, 2, 1, '2026-10-05', '2026-10-07', 2, 2, 378, 'pending', 'HB-DEMO-004'),
    (5, 2, 1, '2026-10-09', '2026-10-11', 2, 2, 378, 'pending', 'HB-DEMO-005'),
    (6, 2, 1, '2026-10-13', '2026-10-15', 2, 2, 378, 'pending', 'HB-DEMO-006'),
    (7, 2, 1, '2026-10-17', '2026-10-19', 2, 2, 378, 'pending', 'HB-DEMO-007'),
    (8, 2, 4, '2026-12-20', '2026-12-23', 2, 3, 477, 'pending', 'HB-DEMO-008');

INSERT INTO payments (
    booking_id, cardholder_name, card_last_four, payment_method,
    payment_amount, payment_status
) VALUES
    (2, 'Demo Reviewer', '4242', 'Demo card', 378, 'approved'),
    (3, 'Demo Traveler', '4242', 'Demo card', 258, 'approved'),
    (4, 'Demo Reviewer', '4242', 'Demo card', 378, 'approved'),
    (5, 'Demo Reviewer', '4242', 'Demo card', 378, 'approved'),
    (6, 'Demo Reviewer', '4242', 'Demo card', 378, 'approved'),
    (7, 'Demo Reviewer', '4242', 'Demo card', 378, 'approved'),
    (8, 'Demo Reviewer', '4242', 'Demo card', 477, 'approved');

UPDATE bookings
SET booking_status = 'completed'
WHERE booking_id IN (2, 3, 4, 5, 6, 7);

UPDATE bookings
SET booking_status = 'confirmed'
WHERE booking_id = 8;

INSERT INTO reviews (user_id, hotel_id, rating, comment) VALUES
    (2, 1, 5, 'Excellent demonstration stay.'),
    (2, 1, 5, 'Comfortable room and helpful service.'),
    (2, 1, 5, 'Enjoyed the location.'),
    (2, 1, 5, 'Would stay again.'),
    (2, 1, 4, 'Very good overall.'),
    (1, 3, 5, 'Great city-center stay.');

COMMIT;
