import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/main.dart';
import 'package:southsea_cinema/views/basket_screen.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/movie_listing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Builds the app and taps a BOOK NOW button to open a listing page.
Future<void> openListing(WidgetTester tester, {bool last = false}) async {
  await tester.pumpWidget(const SouthseaCinemaApp());
  // Waits for the films to load from movies.json.
  await tester.pumpAndSettle();

  final Finder button =
      last ? find.text('BOOK NOW').last : find.text('BOOK NOW').first;

  if (last) {
    // Scroll down to the second movie.
    await tester.drag(
      //simulates a user swiping upwards to scroll down the movie list.
      find.byType(ListView).first,
      const Offset(0, -400), // moves list 400 pixels up
    );
    await tester.pumpAndSettle(); //waits for scroling to finish
  }

  await tester.ensureVisible(button);
  await tester.pumpAndSettle();

  await tester.tap(button); //then presses the button
  await tester.pumpAndSettle();
}

void main() {
  // Runs before each test. It clears cached asset reads, and opens an EMPTY
  // in-memory database and preference store, because app pages read saved
  // bookings and theme settings.
  setUp(() async {
    rootBundle.clear();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    sqfliteFfiInit();
    final Database database = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: CinemaDatabase.instance.createTables,
      ),
    );
    CinemaDatabase.instance.setDatabase(database);
  });

  // Runs after each test, even a failed one: close the database.
  tearDown(() async {
    await CinemaDatabase.instance.close();
  });

  group('Home page widget tests', () {
    // Extra test (not in the worksheet): right after the app is built, the
    // films haven't loaded yet, so a spinner shows. Once everything
    // settles, the spinner is gone and the first film is on screen.
    testWidgets('home page shows a spinner until the films load',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('The Odyssey (15)'), findsNothing);

      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('The Odyssey (15)'), findsOneWidget);
    });

    testWidgets('home page shows title, films and booking buttons',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      expect(find.text(appTitle), findsOneWidget);
      expect(find.text('The Odyssey (15)'), findsOneWidget);
      expect(find.text('The Conjuring 2 (15)'), findsOneWidget);
      expect(find.text('BOOK NOW'), findsNWidgets(2));
    });

    testWidgets('drawer shows only the Home link', (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Movie Listing'), findsNothing);
    });

    // Extra test (not in the worksheet): the basket icon in the app bar
    // opens the basket page.
    testWidgets('basket icon opens the basket page',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.shopping_basket));
      await tester.pumpAndSettle();

      expect(find.byType(BasketScreen), findsOneWidget);
    });
  });

  group('Navigation widget tests', () {
    testWidgets('first BOOK NOW opens the listing for The Odyssey',
        (WidgetTester tester) async {
      await openListing(tester);

      expect(find.byType(MovieListing), findsOneWidget);
      expect(find.text('THE ODYSSEY (15)'), findsOneWidget);
      expect(find.text('Runtime: 2h 53m'), findsOneWidget);
    });

    testWidgets('second BOOK NOW opens the listing for The Conjuring 2',
        (WidgetTester tester) async {
      await openListing(tester, last: true);

      expect(find.text('THE CONJURING 2 (15)'), findsOneWidget);
      expect(find.text('Runtime: 2h 14m'), findsOneWidget);
    });

    testWidgets('listing page shows the film poster',
        (WidgetTester tester) async {
      await openListing(tester);

      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('system back returns to the home page',
        (WidgetTester tester) async {
      await openListing(tester);
      expect(find.byType(MovieListing), findsOneWidget);

      // The listing page has a drawer, so its app bar shows the menu
      // icon, not a back arrow. Use the system back action instead.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(MovieListing), findsNothing);
      expect(find.byType(HomeView), findsOneWidget);
      expect(find.text('BOOK NOW'), findsNWidgets(2));
    });
  });

  group('Theme mode widget tests', () {
    testWidgets('theme choice persists when the app is reopened', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My Settings'));
      await tester.pumpAndSettle();

      final Finder themeTile = find.byType(SwitchListTile);
      expect(tester.widget<SwitchListTile>(themeTile).value, isTrue);
      await tester.tap(find.text('Dark mode'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('SAVE SETTINGS'));
      await tester.tap(find.text('SAVE SETTINGS'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
      final SharedPreferencesAsync prefs = SharedPreferencesAsync();
      expect(await prefs.getString(prefThemeMode), 'light');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My Settings'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
    });
  });

  group('Supported platform tests', () {
    // debugDefaultTargetPlatformOverride lets a test choose a target
    // platform without changing computers. Reset it to null afterwards.
    test('Android is supported', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(isSupportedPlatform(), isTrue);
      debugDefaultTargetPlatformOverride = null;
    });

    test('Other platforms are not supported', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(isSupportedPlatform(), isFalse);
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(isSupportedPlatform(), isFalse);
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(isSupportedPlatform(), isFalse);
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(isSupportedPlatform(), isFalse);
      debugDefaultTargetPlatformOverride = null;
    });

    // Checks the explanation shown on unsupported platforms.
    testWidgets('The unsupported platform screen explains what to do',
        (WidgetTester tester) async {
      await tester.pumpWidget(const UnsupportedPlatformApp());
      expect(find.textContaining('Android emulator'), findsOneWidget);
    });
  });
}
