import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/views/basket_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Worksheet 5, Ex 5 and Worksheet 7, Ex 4: widget tests for the basket page.
//
// A fixed sample film priced at £10.00. The basket page doesn't draw
// posters, so the path never needs to exist.
const Movie testMovie = Movie(
  id: 'test-film',
  title: 'Test Film',
  ageRating: 'PG',
  runtime: '1h 30m',
  description: 'A film used for testing.',
  screeningTime: 'Friday 23 Oct 2026, 20:00',
  price: 10.0,
  posterPath: 'assets/images/test.jpg',
);

void main() {
  // setUp runs before EVERY test. The basket is a singleton, so clear it
  // first. Then open an EMPTY in-memory database with the real bookings
  // table (no sample bookings), and hand it to the CinemaDatabase singleton.
  setUp(() async {
    BasketRepository.instance.clear();
    sqfliteFfiInit();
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

  // tearDown runs after every test, even a failed one: close the database
  // so no data leaks into the next test.
  tearDown(() async {
    await CinemaDatabase.instance.close();
  });

  // Checks the empty state: the message shows and there are no buttons.
  testWidgets('BasketScreen displays empty message when basket has no items', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BasketScreen()));

    expect(find.text('Your basket is empty'), findsOneWidget);
    expect(find.text('BUY TICKETS'), findsNothing);
  });

  // Checks a basket with 2 tickets: the headings, the line, the charges and
  // both buttons show, then tapping the bin icon empties the basket.
  testWidgets('BasketScreen renders items and removes item when delete pressed',
      (WidgetTester tester) async {
    const BasketItem item = BasketItem(
      movie: testMovie,
      quantity: 2,
    );
    BasketRepository.instance.addItem(item);

    await tester.pumpWidget(const MaterialApp(home: BasketScreen()));

    // The heading and the three column headings.
    expect(find.text('MY ORDER'), findsOneWidget);
    expect(find.text('Item'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Price'), findsOneWidget);

    // The ticket line: "2 Tickets", the film in capitals, and its cost.
    expect(find.text('2 Tickets'), findsOneWidget);
    expect(find.textContaining('TEST FILM'), findsOneWidget);
    expect(find.text('£20.00'), findsOneWidget);

    // 2 tickets at £10.00 is £20.00, plus the £4.00 service charge.
    expect(find.text('Service Charge'), findsOneWidget);
    expect(find.text('£4.00'), findsOneWidget);
    expect(find.text('Total Due'), findsOneWidget);
    expect(find.text('£24.00'), findsOneWidget);

    // Both buttons.
    expect(find.text('UPDATE ORDER'), findsOneWidget);
    expect(find.text('BUY TICKETS'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();

    expect(find.text('Your basket is empty'), findsOneWidget);
  });

  // Worksheet 7: checkout must save a numbered booking, clear the basket and
  // show the booking number.
  testWidgets('Checkout saves the booking and clears the basket', (
    WidgetTester tester,
  ) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: testMovie, quantity: 2),
    );
    await tester.pumpWidget(const MaterialApp(home: BasketScreen()));

    // The database save needs REAL asynchronous work to finish. runAsync
    // lets it run, then pumpAndSettle waits for the page to redraw.
    await tester.runAsync(() async {
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });
    await tester.pumpAndSettle();

    // Read the saved bookings in another runAsync call. It returns a
    // nullable list, so check it before reading.
    final List<Booking>? bookings = await tester.runAsync(() async {
      return await CinemaDatabase.instance.getAllBookings();
    });
    final List<Map<String, Object?>>? savedItems =
        await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      return await database.query('booking_items');
    });

    expect(bookings, isNotNull);
    expect(savedItems, isNotNull);
    if (bookings != null && savedItems != null) {
      expect(bookings.length, 1);
      // An empty table starts at 1001.
      expect(bookings[0].bookingNumber, 1001);
      expect(bookings[0].summary, '2 x Test Film');
      // 2 tickets at £10.00 plus the £4.00 service charge.
      expect(bookings[0].total, 24.0);
      expect(savedItems, hasLength(1));
      expect(savedItems.single['booking_id'], bookings.single.id);
      expect(savedItems.single['movie_id'], testMovie.id);
      expect(savedItems.single['title'], testMovie.title);
      expect(savedItems.single['screening_time'], testMovie.screeningTime);
      expect(savedItems.single['unit_price'], testMovie.price);
      expect(savedItems.single['quantity'], 2);
    }
    // The assertions check the database, the basket and the screen, not
    // just a success message.
    expect(BasketRepository.instance.getItems(), isEmpty);
    expect(find.text('Booking 1001 saved'), findsOneWidget);
    expect(find.text('Booking #1001'), findsOneWidget);
    expect(find.text('2 tickets: Test Film'), findsOneWidget);
    expect(find.text(testMovie.screeningTime), findsOneWidget);
    expect(find.text('Unit price: £10.00'), findsOneWidget);
  });

  // An item insert failure must roll back the booking and keep the basket.
  testWidgets('Checkout keeps the basket when an item save fails', (
    WidgetTester tester,
  ) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: testMovie, quantity: 2),
    );

    await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      await database.execute('''
        CREATE TRIGGER fail_booking_item_insert
        BEFORE INSERT ON booking_items
        WHEN NEW.movie_id = 'test-film'
        BEGIN
          SELECT RAISE(ABORT, 'forced item insert failure');
        END
      ''');
    });

    await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
    await tester.runAsync(() async {
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });
    await tester.pumpAndSettle();

    // The ticket is still in the basket, and the error is shown.
    expect(BasketRepository.instance.getItems().length, 1);
    expect(find.text('2 Tickets'), findsOneWidget);
    // textContaining matches any Text that includes these words, which is
    // useful because the full message also contains the database error.
    expect(find.textContaining('Could not save your booking'), findsOneWidget);

    final List<Map<String, Object?>>? bookings =
        await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      return await database.query('bookings');
    });
    final List<Map<String, Object?>>? savedItems =
        await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      return await database.query('booking_items');
    });

    expect(bookings, isEmpty);
    expect(savedItems, isEmpty);
  });

  // Saved bookings are listed newest first. Checking position proves the
  // order, which checking that both texts exist would not.
  testWidgets(
      'BasketScreen lists bookings newest-first and preserves legacy summaries',
      (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1001,
          summary: '1 x Test Film',
          total: 14.0,
          date: '01/01/2026 10:00',
        ),
      );
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1002,
          summary: '2 x Test Film',
          total: 24.0,
          date: '02/01/2026 11:00',
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.text('Booking #1002'), findsOneWidget);
    expect(find.text('Booking #1001'), findsOneWidget);
    expect(find.text('2 x Test Film'), findsOneWidget);
    expect(find.text('1 x Test Film'), findsOneWidget);
    expect(find.text('£24.00'), findsOneWidget);
    expect(find.text('£14.00'), findsOneWidget);
    expect(find.textContaining('Unit price:'), findsNothing);
    // getTopLeft gives a widget's position. A smaller vertical coordinate
    // means that booking is higher up the page.
    final double newestY = tester.getTopLeft(find.text('Booking #1002')).dy;
    final double oldestY = tester.getTopLeft(find.text('Booking #1001')).dy;
    expect(newestY, lessThan(oldestY));
  });

  // With an empty table, the page shows a message instead of a blank space.
  testWidgets('BasketScreen shows a message when there are no bookings', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });

    await tester.pump();

    expect(find.text('No bookings yet'), findsOneWidget);
  });

  // Worksheet 7, Exercise 6 (Advanced).
  // Delete the middle film and check that the first and third remain.
  testWidgets('Deleting the middle film leaves the other two', (
    WidgetTester tester,
  ) async {
    const Movie alpha = Movie(
      id: 'alpha',
      title: 'Alpha Film',
      ageRating: 'PG',
      runtime: '1h 30m',
      description: 'The first film.',
      screeningTime: 'Friday 23 Oct 2026, 20:00',
      price: 10.0,
      posterPath: 'assets/images/test.jpg',
    );

    const Movie beta = Movie(
      id: 'beta',
      title: 'Beta Film',
      ageRating: 'PG',
      runtime: '1h 30m',
      description: 'The second film.',
      screeningTime: 'Friday 23 Oct 2026, 20:00',
      price: 10.0,
      posterPath: 'assets/images/test.jpg',
    );

    const Movie gamma = Movie(
      id: 'gamma',
      title: 'Gamma Film',
      ageRating: 'PG',
      runtime: '1h 30m',
      description: 'The third film.',
      screeningTime: 'Friday 23 Oct 2026, 20:00',
      price: 10.0,
      posterPath: 'assets/images/test.jpg',
    );

    BasketRepository.instance.addItem(
      const BasketItem(movie: alpha, quantity: 1),
    );

    BasketRepository.instance.addItem(
      const BasketItem(movie: beta, quantity: 1),
    );

    BasketRepository.instance.addItem(
      const BasketItem(movie: gamma, quantity: 1),
    );

    await tester.pumpWidget(const MaterialApp(home: BasketScreen()));

    expect(find.byIcon(Icons.delete_outline), findsNWidgets(3));

    await tester.tap(find.byKey(const Key('delete_item_1')));
    await tester.pump();

    expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
    expect(find.textContaining('ALPHA FILM'), findsOneWidget);
    expect(find.textContaining('BETA FILM'), findsNothing);
    expect(find.textContaining('GAMMA FILM'), findsOneWidget);

    final List<BasketItem> remaining = BasketRepository.instance.getItems();

    expect(remaining.length, 2);
    expect(remaining[0].movie.title, 'Alpha Film');
    expect(remaining[1].movie.title, 'Gamma Film');
  });
}
