import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/views/basket_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const Movie nosferatu = Movie(
  id: 'nosferatu',
  title: 'Nosferatu',
  synopsis: 'A gothic tale.',
  ageRating: '18',
  screeningTime: 'Sunday 18 Oct 2026, 14:00',
  ticketPrice: 8.00,
  posterPath: 'assets/images/nosferatu.jpg',
);

const Movie coraline = Movie(
  id: 'coraline',
  title: 'Coraline',
  synopsis: 'A curious girl finds a secret door.',
  ageRating: 'PG',
  screeningTime: 'Sunday 25 Oct 2026, 11:00',
  ticketPrice: 5.00,
  posterPath: 'assets/images/coraline.jpg',
);

const Movie getOut = Movie(
  id: 'get-out',
  title: 'Get Out',
  synopsis: 'A young man visits the family estate of his girlfriend.',
  ageRating: '15',
  screeningTime: 'Saturday 24 Oct 2026, 19:30',
  ticketPrice: 6.50,
  posterPath: 'assets/images/get_out.jpg',
);

void main() {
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

  tearDown(() async {
    await CinemaDatabase.instance.close();
  });

  testWidgets('BasketView displays empty message when basket has no tickets',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: BasketView()));

    expect(find.text('Your basket is empty'), findsOneWidget);
    expect(find.text('BUY TICKETS'), findsNothing);
  });

  testWidgets('BasketView lists tickets with the service charge and total',
      (WidgetTester tester) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: nosferatu, quantity: 2),
    );
    BasketRepository.instance.addItem(
      const BasketItem(movie: coraline, quantity: 1),
    );

    await tester.pumpWidget(const MaterialApp(home: BasketView()));

    expect(find.text('MY ORDER'), findsOneWidget);
    expect(find.text('2 Tickets'), findsOneWidget);
    expect(
      find.text(
        '2 Standard\nNOSFERATU, Sunday 18 Oct 2026, 14:00, '
        'Southsea Cinema Room',
      ),
      findsOneWidget,
    );
    expect(find.text('£16.00'), findsOneWidget);
    expect(find.text('1 Ticket'), findsOneWidget);
    expect(find.text('£5.00'), findsOneWidget);
    expect(find.text('£4.00'), findsOneWidget);
    expect(find.text('£25.00'), findsOneWidget);
    expect(find.text('BUY TICKETS'), findsOneWidget);
  });

  testWidgets('Deleting the second line keeps the first',
      (WidgetTester tester) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: nosferatu, quantity: 2),
    );
    BasketRepository.instance.addItem(
      const BasketItem(movie: coraline, quantity: 1),
    );
    await tester.pumpWidget(const MaterialApp(home: BasketView()));

    await tester.tap(find.byIcon(Icons.delete_outline).last);
    await tester.pump();

    expect(find.text('1 Ticket'), findsNothing);
    expect(find.text('2 Tickets'), findsOneWidget);
    expect(find.text('£20.00'), findsOneWidget);
    expect(BasketRepository.instance.getItems().length, 1);
    expect(BasketRepository.instance.getItems()[0].movie.id, 'nosferatu');
  });

  testWidgets('BUY TICKETS saves a numbered booking and clears the basket',
      (WidgetTester tester) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: nosferatu, quantity: 2),
    );
    await tester.pumpWidget(const MaterialApp(home: BasketView()));
    await tester.runAsync(() async {
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });
    await tester.pumpAndSettle();

    final List<Booking>? bookings = await tester.runAsync(() async {
      return await CinemaDatabase.instance.getAllBookings();
    });
    expect(bookings, isNotNull);
    if (bookings != null) {
      expect(bookings.length, 1);
      expect(bookings[0].bookingNumber, 1001);
      expect(bookings[0].summary, '2 x Nosferatu');
      expect(bookings[0].total, 20.00);
      expect(bookings[0].items.length, 1);
      expect(bookings[0].items[0].movieId, 'nosferatu');
      expect(bookings[0].items[0].ticketPrice, 8.00);
      expect(bookings[0].items[0].quantity, 2);
    }
    expect(BasketRepository.instance.getItems(), isEmpty);
    expect(find.text('Your basket is empty'), findsOneWidget);
    expect(find.text('Thank you, booking 1001 is confirmed.'), findsOneWidget);
    expect(find.text('Booking #1001'), findsOneWidget);
    expect(find.text('2 x Nosferatu at £8.00 each: £16.00'), findsOneWidget);
  });

  testWidgets('BUY TICKETS keeps the basket when saving fails',
      (WidgetTester tester) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: nosferatu, quantity: 2),
    );
    await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      await database.execute('DROP TABLE booking_items');
    });
    await tester.pumpWidget(const MaterialApp(home: BasketView()));
    await tester.runAsync(() async {
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });
    await tester.pumpAndSettle();

    expect(BasketRepository.instance.getItems().length, 1);
    expect(find.text('2 Tickets'), findsOneWidget);
    expect(find.textContaining('Could not save your booking'), findsOneWidget);
    final List<Map<String, Object?>>? rows = await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      return database.query('bookings');
    });
    expect(rows, isEmpty);
  });

  testWidgets('Past bookings are listed with the newest first',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1001,
          summary: '1 x Coraline',
          total: 9.00,
          date: '01/11/2026 10:00',
        ),
      );
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1002,
          summary: '2 x Nosferatu',
          total: 20.00,
          date: '02/11/2026 11:00',
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: BasketView()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.text('Booking #1002'), findsOneWidget);
    expect(find.text('Booking #1001'), findsOneWidget);
    expect(find.text('2 x Nosferatu'), findsOneWidget);
    expect(find.text('£20.00'), findsOneWidget);
    final double newestY = tester.getTopLeft(find.text('Booking #1002')).dy;
    final double oldestY = tester.getTopLeft(find.text('Booking #1001')).dy;
    expect(newestY, lessThan(oldestY));
  });

  testWidgets('Past bookings list the films of itemised bookings',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1001,
          summary: '1 x Coraline',
          total: 9.00,
          date: '01/11/2026 10:00',
        ),
      );
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1002,
          summary: 'Summary hidden by the item lines',
          total: 25.00,
          date: '02/11/2026 11:00',
          items: [
            BookingItem(
              movieId: 'nosferatu',
              movieTitle: 'Nosferatu',
              ticketPrice: 8.00,
              quantity: 2,
            ),
            BookingItem(
              movieId: 'coraline',
              movieTitle: 'Coraline',
              ticketPrice: 5.00,
              quantity: 1,
            ),
          ],
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: BasketView()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.text('1 x Coraline'), findsOneWidget);
    expect(find.text('Summary hidden by the item lines'), findsNothing);
    expect(find.text('2 x Nosferatu at £8.00 each: £16.00'), findsOneWidget);
    expect(find.text('1 x Coraline at £5.00 each: £5.00'), findsOneWidget);
    expect(find.text('£25.00'), findsOneWidget);
  });

  testWidgets('Past bookings shows a message when there are none',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketView()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.text('No past bookings yet'), findsOneWidget);
  });

  testWidgets('Past bookings shows a message when they cannot load',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      await database.execute('DROP TABLE bookings');
      await tester.pumpWidget(const MaterialApp(home: BasketView()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.textContaining('Could not load past bookings'), findsOneWidget);
  });

  testWidgets('Deleting the middle film keeps the other two',
      (WidgetTester tester) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: nosferatu, quantity: 1),
    );
    BasketRepository.instance.addItem(
      const BasketItem(movie: getOut, quantity: 2),
    );
    BasketRepository.instance.addItem(
      const BasketItem(movie: coraline, quantity: 3),
    );
    await tester.pumpWidget(const MaterialApp(home: BasketView()));

    await tester.tap(find.byKey(const Key('delete-get-out')));
    await tester.pump();

    final List<BasketItem> items = BasketRepository.instance.getItems();
    expect(items.length, 2);
    expect(items[0].movie.id, 'nosferatu');
    expect(items[1].movie.id, 'coraline');
    expect(find.text('1 Ticket'), findsOneWidget);
    expect(find.text('2 Tickets'), findsNothing);
    expect(find.text('3 Tickets'), findsOneWidget);
  });
}
