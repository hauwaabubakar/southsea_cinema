import 'package:path/path.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:sqflite/sqflite.dart';

// Worksheet 7, Ex 3: the one place that talks to SQLite.
// Screens call this helper instead of repeating SQL.
class CinemaDatabase {
  // A PRIVATE constructor, so no other file can make a second helper.
  CinemaDatabase._internal();

  // The one shared helper. "static" means it belongs to the class itself.
  static final CinemaDatabase instance = CinemaDatabase._internal();

  // The open connection. It starts as null, because nothing is open yet.
  static Database? _database;

  // Lets tests supply their own connection (an in-memory one).
  void setDatabase(Database? db) {
    _database = db;
  }

  // A getter, so callers write "await database" with no brackets.
  // Future<Database> means the connection arrives later.
  Future<Database> get database async {
    // Copy the field into a local variable. After the null check, Dart
    // knows the local copy cannot be null inside the if block.
    final Database? cachedDatabase = _database;
    if (cachedDatabase != null) {
      return cachedDatabase;
    }

    // First call: open the database file and remember the connection.
    final Database db = await _initDB('cinema_data.db');
    _database = db;
    return db;
  }

  // Opens the database file, creating it if it does not exist yet.
  Future<Database> _initDB(String fileName) async {
    // getDatabasesPath finds the app's own private database folder.
    final String folder = await getDatabasesPath();
    // join combines the folder and file name using the right separator
    // for the operating system.
    final String filePath = join(folder, fileName);
    final Database db = await openDatabase(
      filePath,
      version: 1,
      // _createDB is passed WITHOUT brackets: we hand over the function
      // itself, and sqflite calls it, only when the file is first created.
      onCreate: _createDB,
    );
    return db;
  }

  // Creates the bookings table. Its name has no underscore, so tests can
  // call it directly to get the same table without the sample bookings.
  Future<void> createTables(Database db, int version) async {
    // execute runs SQL that returns no rows. The triple quotes let a Dart
    // string span several lines. The column names match the keys used by
    // Booking.toMap.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_number INTEGER NOT NULL,
        summary TEXT NOT NULL,
        total REAL NOT NULL,
        date TEXT NOT NULL
      )
    ''');
  }

  // Runs ONCE, when the database file is first created: makes the table,
  // then adds three sample past bookings (seeding). Reopening the app does
  // not add them again. Each total includes the £4.00 service charge.
  Future<void> _createDB(Database db, int version) async {
    await createTables(db, version);

    await db.insert('bookings', <String, Object?>{
      'booking_number': 1003,
      'summary': '2 x The Odyssey',
      'total': 19.00,
      'date': '18/04/2026 12:45',
    });

    await db.insert('bookings', <String, Object?>{
      'booking_number': 1002,
      'summary': '1 x The Conjuring 2',
      'total': 11.50,
      'date': '02/03/2026 18:10',
    });

    await db.insert('bookings', <String, Object?>{
      'booking_number': 1001,
      'summary': '3 x The Odyssey',
      'total': 26.50,
      'date': '11/01/2026 13:02',
    });
  }

  // Saves one booking and returns the id SQLite gave its row.
  Future<int> insertBooking(Booking booking) async {
    final Database db = await database;
    final int id = await db.insert('bookings', booking.toMap());
    return id;
  }

  // Reads every saved booking, highest booking number first.
  Future<List<Booking>> getAllBookings() async {
    final Database db = await database;
    // query builds a SELECT. DESC means descending, so the biggest booking
    // number comes first. We sort by number, not by the date text.
    final List<Map<String, Object?>> records = await db.query(
      'bookings',
      orderBy: 'booking_number DESC',
    );

    // Turn each row (a Map) into a Booking object.
    final List<Booking> bookings = [];
    for (final Map<String, Object?> row in records) {
      bookings.add(Booking.fromMap(row));
    }
    return bookings;
  }

  // Booking numbers start at 1001. The next one is the current maximum + 1.
  Future<int> getNextBookingNumber() async {
    final Database db = await database;
    // rawQuery runs SQL that we write ourselves. MAX finds the largest
    // value, and "as max_num" gives the result a column name.
    final List<Map<String, Object?>> records = await db.rawQuery(
      'SELECT MAX(booking_number) as max_num FROM bookings',
    );

    if (records.isEmpty) {
      return 1001;
    }

    // MAX returns null when the table has no rows.
    final Object? maxValue = records[0]['max_num'];
    if (maxValue == null) {
      return 1001;
    }

    final int currentMax = maxValue as int;
    return currentMax + 1;
  }

  // Closes the connection and forgets it. Tests use this after each test
  // so no data leaks into the next one.
  Future<void> close() async {
    final Database? cachedDatabase = _database;
    if (cachedDatabase != null) {
      await cachedDatabase.close();
      _database = null;
    }
  }
}
