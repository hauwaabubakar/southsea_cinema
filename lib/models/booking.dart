import 'package:southsea_cinema/models/booking_item.dart';

//It creates a Booking object using information from a Map factory
// SQLite generate a unique id automatically.

class Booking {
  final int? id;
  final int bookingNumber;
  final String summary;
  final String date;
  final double total;
  final List<BookingItem> items;

  const Booking({
    this.id,
    required this.bookingNumber,
    required this.summary,
    required this.date,
    required this.total,
    this.items = const <BookingItem>[],
  });

  // Convert a Booking into a Map.
  Map<String, Object?> toMap() {
    final Map<String, Object?> data = <String, Object?>{
      'booking_number': bookingNumber,
      'summary': summary,
      'date': date,
      'total': total,
    };

    // Add the id only if it exists.
    if (id != null) {
      data['id'] = id;
    }

    return data;
  }

  // Convert a Map into a Booking.
  factory Booking.fromMap(
    Map<String, Object?> map, {
    List<BookingItem> items = const <BookingItem>[],
  }) {
    final int bookingNumber = map['booking_number'] as int;
    final String summary = map['summary'] as String;

    final num totalNumber = map['total'] as num;
    final double total = totalNumber.toDouble();

    final String date = map['date'] as String;

    return Booking(
      id: map['id'] as int?,
      bookingNumber: bookingNumber,
      summary: summary,
      total: total,
      date: date,
      items: items,
    );
  }
}
