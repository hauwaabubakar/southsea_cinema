import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/models/movie.dart';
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
        version: 2,
        onConfigure: CinemaDatabase.instance.configureDatabase,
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

  test('version 2 creates booking_items with an enforced booking foreign key',
      () async {
    final Database database = await CinemaDatabase.instance.database;

    final List<Map<String, Object?>> tables = await database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    expect(
      tables.map((Map<String, Object?> row) => row['name']),
      containsAll(<String>['bookings', 'booking_items']),
    );

    final List<Map<String, Object?>> foreignKeys =
        await database.rawQuery('PRAGMA foreign_key_list(booking_items)');
    expect(foreignKeys, hasLength(1));
    expect(foreignKeys.single['table'], 'bookings');
    expect(foreignKeys.single['from'], 'booking_id');
    expect(foreignKeys.single['to'], 'id');

    final List<Map<String, Object?>> enforcement =
        await database.rawQuery('PRAGMA foreign_keys');
    expect(enforcement.single.values.single, 1);

    await expectLater(
      database.insert('booking_items', <String, Object?>{
        'booking_id': -1,
        'movie_id': 'the-odyssey',
        'title': 'The Odyssey',
        'screening_time': 'Thursday 22 Oct 2026, 18:00',
        'unit_price': 7.50,
        'quantity': 1,
      }),
      throwsA(anything),
    );
  });

  test('version 1 bookings survive upgrade to version 2', () async {
    final Directory temporaryDirectory =
        await Directory.systemTemp.createTemp('cinema_db_migration_');
    final String databasePath =
        path.join(temporaryDirectory.path, 'cinema_data.db');

    try {
      late int existingBookingId;
      final Database versionOneDatabase =
          await databaseFactoryFfiNoIsolate.openDatabase(
        databasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (Database database, int version) async {
            await database.execute('''
              CREATE TABLE bookings (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                booking_number INTEGER NOT NULL,
                summary TEXT NOT NULL,
                total REAL NOT NULL,
                date TEXT NOT NULL
              )
            ''');
            existingBookingId = await database.insert(
              'bookings',
              <String, Object?>{
                'booking_number': 1012,
                'summary': '2 x The Odyssey',
                'total': 19.00,
                'date': '01/02/2026 10:30',
              },
            );
          },
        ),
      );
      await versionOneDatabase.close();

      final Database versionTwoDatabase =
          await databaseFactoryFfiNoIsolate.openDatabase(
        databasePath,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: CinemaDatabase.instance.configureDatabase,
          onCreate: CinemaDatabase.instance.createTables,
          onUpgrade: CinemaDatabase.instance.upgradeDatabase,
        ),
      );

      try {
        final List<Map<String, Object?>> bookings =
            await versionTwoDatabase.query('bookings');
        expect(bookings, hasLength(1));
        expect(bookings.single['id'], existingBookingId);
        expect(bookings.single['booking_number'], 1012);
        expect(bookings.single['summary'], '2 x The Odyssey');
        expect(bookings.single['total'], 19.00);
        expect(bookings.single['date'], '01/02/2026 10:30');

        final List<Map<String, Object?>> bookingColumns =
            await versionTwoDatabase.rawQuery('PRAGMA table_info(bookings)');
        expect(
          bookingColumns.map((Map<String, Object?> row) => row['name']),
          <String>['id', 'booking_number', 'summary', 'total', 'date'],
        );

        final List<Map<String, Object?>> bookingItems =
            await versionTwoDatabase.query('booking_items');
        expect(bookingItems, isEmpty);
      } finally {
        await versionTwoDatabase.close();
      }
    } finally {
      await temporaryDirectory.delete(recursive: true);
    }
  });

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

  test('insertBooking saves all item snapshots with the generated booking id',
      () async {
    const BasketItem odyssey = BasketItem(
      movie: Movie(
        id: 'the-odyssey',
        title: 'The Odyssey',
        ageRating: '15',
        runtime: '2h 53m',
        description: 'A film.',
        screeningTime: 'Thursday 22 Oct 2026, 18:00',
        price: 7.50,
        posterPath: 'assets/images/the_odyessey.jpg',
      ),
      quantity: 2,
    );
    const BasketItem conjuring = BasketItem(
      movie: Movie(
        id: 'the-conjuring-2',
        title: 'The Conjuring 2',
        ageRating: '15',
        runtime: '2h 14m',
        description: 'A film.',
        screeningTime: 'Friday 23 Oct 2026, 20:00',
        price: 8.00,
        posterPath: 'assets/images/the_conjuring_2.jpg',
      ),
      quantity: 1,
    );

    final int bookingId = await CinemaDatabase.instance.insertBooking(
      buildBooking(1001, '2 x The Odyssey, 1 x The Conjuring 2', 27.00),
      basketItems: const <BasketItem>[odyssey, conjuring],
    );

    final Database database = await CinemaDatabase.instance.database;
    final List<Map<String, Object?>> savedItems =
        await database.query('booking_items');

    expect(savedItems, <Map<String, Object?>>[
      <String, Object?>{
        'booking_id': bookingId,
        'movie_id': 'the-odyssey',
        'title': 'The Odyssey',
        'screening_time': 'Thursday 22 Oct 2026, 18:00',
        'unit_price': 7.50,
        'quantity': 2,
      },
      <String, Object?>{
        'booking_id': bookingId,
        'movie_id': 'the-conjuring-2',
        'title': 'The Conjuring 2',
        'screening_time': 'Friday 23 Oct 2026, 20:00',
        'unit_price': 8.00,
        'quantity': 1,
      },
    ]);
  });

  test('insertBooking rolls back the booking if an item insert fails',
      () async {
    final Database database = await CinemaDatabase.instance.database;
    await database.execute('''
      CREATE TRIGGER fail_booking_item_insert
      BEFORE INSERT ON booking_items
      WHEN NEW.movie_id = 'the-conjuring-2'
      BEGIN
        SELECT RAISE(ABORT, 'forced item insert failure');
      END
    ''');

    const BasketItem odyssey = BasketItem(
      movie: Movie(
        id: 'the-odyssey',
        title: 'The Odyssey',
        ageRating: '15',
        runtime: '2h 53m',
        description: 'A film.',
        screeningTime: 'Thursday 22 Oct 2026, 18:00',
        price: 7.50,
        posterPath: 'assets/images/the_odyessey.jpg',
      ),
      quantity: 2,
    );
    const BasketItem conjuring = BasketItem(
      movie: Movie(
        id: 'the-conjuring-2',
        title: 'The Conjuring 2',
        ageRating: '15',
        runtime: '2h 14m',
        description: 'A film.',
        screeningTime: 'Friday 23 Oct 2026, 20:00',
        price: 8.00,
        posterPath: 'assets/images/the_conjuring_2.jpg',
      ),
      quantity: 1,
    );

    await expectLater(
      CinemaDatabase.instance.insertBooking(
        buildBooking(1001, '2 x The Odyssey, 1 x The Conjuring 2', 27.00),
        basketItems: const <BasketItem>[odyssey, conjuring],
      ),
      throwsA(anything),
    );

    expect(await database.query('bookings'), isEmpty);
    expect(await database.query('booking_items'), isEmpty);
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

  test('getAllBookings attaches item snapshots and preserves legacy bookings',
      () async {
    const BasketItem item = BasketItem(
      movie: Movie(
        id: 'the-odyssey',
        title: 'The Odyssey',
        ageRating: '15',
        runtime: '2h 53m',
        description: 'A film.',
        screeningTime: 'Thursday 22 Oct 2026, 18:00',
        price: 7.50,
        posterPath: 'assets/images/the_odyessey.jpg',
      ),
      quantity: 2,
    );

    final int itemizedId = await CinemaDatabase.instance.insertBooking(
      buildBooking(1002, '2 x The Odyssey', 19.00),
      basketItems: const <BasketItem>[item],
    );
    final int legacyId = await CinemaDatabase.instance.insertBooking(
      buildBooking(1001, '1 x The Conjuring 2', 11.50),
    );

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();

    expect(
      bookings.map((Booking booking) => booking.bookingNumber),
      <int>[1002, 1001],
    );

    final Booking itemizedBooking = bookings.first;
    expect(itemizedBooking.id, itemizedId);
    expect(itemizedBooking.summary, '2 x The Odyssey');
    expect(itemizedBooking.total, 19.00);
    expect(itemizedBooking.items, hasLength(1));
    final BookingItem savedItem = itemizedBooking.items.single;
    expect(savedItem.bookingId, itemizedId);
    expect(savedItem.movieId, 'the-odyssey');
    expect(savedItem.movieTitle, 'The Odyssey');
    expect(savedItem.screeningTime, 'Thursday 22 Oct 2026, 18:00');
    expect(savedItem.unitPrice, 7.50);
    expect(savedItem.quantity, 2);

    final Booking legacyBooking = bookings.last;
    expect(legacyBooking.id, legacyId);
    expect(legacyBooking.summary, '1 x The Conjuring 2');
    expect(legacyBooking.total, 11.50);
    expect(legacyBooking.items, isEmpty);
  });
}
