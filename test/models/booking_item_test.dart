import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  const BookingItem bookingItem = BookingItem(
    bookingId: 12,
    movieId: 'the-odyssey',
    movieTitle: 'The Odyssey',
    screeningTime: 'Thursday 22 Oct 2026, 18:00',
    unitPrice: 7.50,
    quantity: 2,
  );

  test('Booking item maps to the database column names', () {
    expect(bookingItem.toMap(), <String, Object?>{
      'booking_id': 12,
      'movie_id': 'the-odyssey',
      'title': 'The Odyssey',
      'screening_time': 'Thursday 22 Oct 2026, 18:00',
      'unit_price': 7.50,
      'quantity': 2,
    });
  });

  test('Booking item restores from a database map', () {
    final BookingItem restored = BookingItem.fromMap(<String, Object?>{
      'booking_id': 12,
      'movie_id': 'the-odyssey',
      'title': 'The Odyssey',
      'screening_time': 'Thursday 22 Oct 2026, 18:00',
      'unit_price': 7.5,
      'quantity': 2,
    });

    expect(restored.toMap(), bookingItem.toMap());
  });

  test('Whole-number SQLite prices become doubles', () {
    final Map<String, Object?> row = bookingItem.toMap();
    row['unit_price'] = 7;

    final BookingItem restored = BookingItem.fromMap(row);

    expect(restored.unitPrice, 7.0);
    expect(restored.unitPrice, isA<double>());
  });
}
