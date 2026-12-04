import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';

// Worksheet 7, Ex 2: tests for the Booking model, the same three checks the
// worksheet makes for OrderRecord.
void main() {
  // A reusable sample booking. It has no id, because a new booking has not
  // been saved yet.
  const Booking booking = Booking(
    bookingNumber: 1004,
    summary: '2 x The Odyssey',
    total: 19.00,
    date: '01/01/2026 09:05',
  );

  // The database gives each row its id on insertion, so a new booking has
  // none, and its map leaves the id out.
  test('New bookings omit database ids and convert to map', () {
    expect(booking.id, isNull);
    expect(booking.toMap(), <String, Object?>{
      'booking_number': 1004,
      'summary': '2 x The Odyssey',
      'total': 19.00,
      'date': '01/01/2026 09:05',
    });
  });

  // A complete row, including its id, becomes a Booking and back again.
  test('A database map converts back into a booking', () {
    final Map<String, Object?> row = <String, Object?>{
      'id': 7,
      'booking_number': 1010,
      'summary': '1 x The Conjuring 2',
      'total': 11.5,
      'date': '02/01/2026 10:20',
    };

    final Booking restored = Booking.fromMap(row);
    expect(restored.id, 7);
    expect(restored.bookingNumber, 1010);
    expect(restored.summary, '1 x The Conjuring 2');
    expect(restored.total, 11.5);
    expect(restored.date, '02/01/2026 10:20');
    expect(restored.toMap(), row);
  });

  // SQLite may return a whole number for a total. The num conversion must
  // still give a double, because Booking.total is a double.
  test('Whole-number SQLite totals become doubles', () {
    final Map<String, Object?> row = booking.toMap();
    row['total'] = 6;

    final Booking restored = Booking.fromMap(row);
    expect(restored.total, 6.0);
    expect(restored.total, isA<double>());
  });

  test('Booking can hold item snapshots without changing its row mapping', () {
    const BookingItem item = BookingItem(
      bookingId: 7,
      movieId: 'the-odyssey',
      movieTitle: 'The Odyssey',
      screeningTime: 'Thursday 22 Oct 2026, 18:00',
      unitPrice: 7.50,
      quantity: 2,
    );
    const Booking bookingWithItems = Booking(
      id: 7,
      bookingNumber: 1010,
      summary: '2 x The Odyssey',
      date: '02/01/2026 10:20',
      total: 19.00,
      items: <BookingItem>[item],
    );

    expect(bookingWithItems.items, <BookingItem>[item]);
    expect(bookingWithItems.toMap(), <String, Object?>{
      'booking_number': 1010,
      'summary': '2 x The Odyssey',
      'date': '02/01/2026 10:20',
      'total': 19.00,
      'id': 7,
    });
  });
}
