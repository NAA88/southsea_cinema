import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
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

  tearDown(() async {
    await CinemaDatabase.instance.close();
  });

  const BookingItem nosferatuTickets = BookingItem(
    movieId: 'nosferatu',
    movieTitle: 'Nosferatu',
    ticketPrice: 8.00,
    quantity: 2,
  );

  const BookingItem coralineTicket = BookingItem(
    movieId: 'coraline',
    movieTitle: 'Coraline',
    ticketPrice: 5.00,
    quantity: 1,
  );

  Booking buildBooking(int bookingNumber, String summary, double total) {
    return Booking(
      bookingNumber: bookingNumber,
      summary: summary,
      total: total,
      date: '01/11/2026 10:00',
    );
  }

  test('insertBooking stores a booking and returns its id', () async {
    final int id = await CinemaDatabase.instance.insertBooking(
      buildBooking(1001, '1 x Nosferatu', 12.00),
    );
    expect(id, greaterThan(0));

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings.length, 1);
    expect(bookings[0].id, id);
    expect(bookings[0].bookingNumber, 1001);
    expect(bookings[0].summary, '1 x Nosferatu');
    expect(bookings[0].total, 12.00);
  });

  test('getAllBookings returns the highest booking number first', () async {
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1001, 'First', 9.0),
    );
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1003, 'Third', 17.0),
    );
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1002, 'Second', 12.0),
    );

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings[0].bookingNumber, 1003);
    expect(bookings[1].bookingNumber, 1002);
    expect(bookings[2].bookingNumber, 1001);
  });

  test('getNextBookingNumber starts at 1001 and follows the maximum', () async {
    expect(await CinemaDatabase.instance.getNextBookingNumber(), 1001);

    await CinemaDatabase.instance.insertBooking(
      buildBooking(1005, 'Booking', 9.0),
    );
    expect(await CinemaDatabase.instance.getNextBookingNumber(), 1006);
  });

  test('insertBooking saves a booking and its items together', () async {
    final int id = await CinemaDatabase.instance.insertBooking(
      const Booking(
        bookingNumber: 1001,
        summary: '2 x Nosferatu, 1 x Coraline',
        total: 25.00,
        date: '01/11/2026 10:00',
        items: [nosferatuTickets, coralineTicket],
      ),
    );

    final Database db = await CinemaDatabase.instance.database;
    final List<Map<String, Object?>> rows = await db.query(
      'booking_items',
      orderBy: 'id',
    );
    expect(rows.length, 2);
    expect(rows[0]['booking_id'], id);
    expect(rows[1]['booking_id'], id);

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings[0].items.length, 2);
    expect(bookings[0].items[0].movieTitle, 'Nosferatu');
    expect(bookings[0].items[0].ticketPrice, 8.00);
    expect(bookings[0].items[0].quantity, 2);
    expect(bookings[0].items[0].lineTotal, 16.00);
    expect(bookings[0].items[1].movieId, 'coraline');
  });

  test('a failed item insert saves nothing from that booking', () async {
    await expectLater(
      CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1001,
          summary: 'Invalid booking',
          total: 20.00,
          date: '01/11/2026 10:00',
          items: [
            nosferatuTickets,
            BookingItem(
              movieId: 'coraline',
              movieTitle: 'Coraline',
              ticketPrice: 5.00,
              quantity: 0,
            ),
          ],
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );

    final Database db = await CinemaDatabase.instance.database;
    expect(await db.query('bookings'), isEmpty);
    expect(await db.query('booking_items'), isEmpty);
  });

  test('reopening a version 1 file keeps its bookings', () async {
    final Directory folder = await Directory.systemTemp.createTemp(
      'cinema_migration_',
    );
    final String filePath = join(folder.path, 'bookings.db');
    final Map<String, Object?> oldBooking = <String, Object?>{
      'id': 1,
      'booking_number': 1003,
      'summary': '2 x Coraline',
      'total': 14.00,
      'date': '20/10/2026 18:00',
    };
    try {
      final Database oldDatabase =
          await databaseFactoryFfiNoIsolate.openDatabase(
        filePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (Database db, int version) async {
            await db.execute('''
              CREATE TABLE bookings (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                booking_number INTEGER NOT NULL,
                summary TEXT NOT NULL,
                total REAL NOT NULL,
                date TEXT NOT NULL
              )
            ''');
          },
        ),
      );
      await oldDatabase.insert('bookings', oldBooking);
      await oldDatabase.close();

      await CinemaDatabase.instance.close();
      final Database upgraded = await CinemaDatabase.instance.open(filePath);
      CinemaDatabase.instance.setDatabase(upgraded);

      expect(await upgraded.getVersion(), 2);
      expect(await upgraded.query('bookings'), [oldBooking]);
      expect(await upgraded.query('booking_items'), isEmpty);
      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      expect(bookings.length, 1);
      expect(bookings[0].summary, '2 x Coraline');
      expect(bookings[0].items, isEmpty);
      expect(await CinemaDatabase.instance.getNextBookingNumber(), 1004);
    } finally {
      await CinemaDatabase.instance.close();
      await folder.delete(recursive: true);
    }
  });

  test('the app database opens at version 2 with two sample bookings',
      () async {
    await CinemaDatabase.instance.close();
    final Directory folder = await Directory.systemTemp.createTemp('cinema_');
    await databaseFactoryFfiNoIsolate.setDatabasesPath(folder.path);
    try {
      final Database db = await CinemaDatabase.instance.database;
      expect(await db.getVersion(), 2);
      final List<Map<String, Object?>> foreignKeys = await db.rawQuery(
        'PRAGMA foreign_keys',
      );
      expect(foreignKeys[0]['foreign_keys'], 1);
      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      expect(bookings.length, 2);
      expect(bookings[0].bookingNumber, 1002);
      expect(bookings[1].bookingNumber, 1001);
      expect(File(join(folder.path, 'cinema_data.db')).existsSync(), isTrue);
    } finally {
      await CinemaDatabase.instance.close();
      await folder.delete(recursive: true);
    }
  });
}
