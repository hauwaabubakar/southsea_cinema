import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Worksheet 7, Ex 3: tests for CinemaDatabase using an in-memory database,
// so no emulator is needed.
void main() {
  // setUp runs before EVERY test: open an EMPTY in-memory database, create
  // the real bookings table, and give the connection to the singleton.
  setUp(() async {
    // Prepares the native SQLite library on this computer.
    sqfliteFfiInit();
    // inMemoryDatabasePath keeps the rows in memory, so closing the
    // connection throws them away.
    final Database database = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        // The app's own createTables, so the tests use the real table
        // definition (without the seed bookings).
        onCreate: CinemaDatabase.instance.createTables,
      ),
    );
    CinemaDatabase.instance.setDatabase(database);
  });

  // tearDown runs after every test, even if it fails.
  tearDown(() async {
    await CinemaDatabase.instance.close();
  });

  // A small fixture builder: makes a booking with chosen values and a fixed
  // date.
  Booking buildBooking(int bookingNumber, String summary, double total) {
    return Booking(
      bookingNumber: bookingNumber,
      summary: summary,
      total: total,
      date: '01/01/2026 10:00',
    );
  }

  // Checks toMap, SQLite insertion and fromMap together.
  test('insertBooking stores a booking and returns its id', () async {
    final int id = await CinemaDatabase.instance.insertBooking(
      buildBooking(1001, '1 x The Odyssey', 11.50),
    );
    expect(id, greaterThan(0));

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings.length, 1);
    expect(bookings[0].id, id);
    expect(bookings[0].summary, '1 x The Odyssey');
    expect(bookings[0].total, 11.50);
  });

  // An empty table starts at 1001. After saving 1005, the next is 1006.
  test('getNextBookingNumber increments the current maximum', () async {
    expect(await CinemaDatabase.instance.getNextBookingNumber(), 1001);

    await CinemaDatabase.instance.insertBooking(
      buildBooking(1005, 'Booking', 9.0),
    );
    expect(await CinemaDatabase.instance.getNextBookingNumber(), 1006);
  });

  // Saved out of order, but read back with the highest number first.
  test('getAllBookings returns newest booking number first', () async {
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1001, 'First', 9.0),
    );
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1003, 'Third', 13.0),
    );
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1002, 'Second', 11.0),
    );

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings[0].bookingNumber, 1003);
    expect(bookings[1].bookingNumber, 1002);
    expect(bookings[2].bookingNumber, 1001);
  });
}
