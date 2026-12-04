import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  const BookingItem item = BookingItem(
    movieId: 'nosferatu',
    movieTitle: 'Nosferatu',
    ticketPrice: 8.00,
    quantity: 2,
  );

  test('lineTotal multiplies the ticket price by the quantity', () {
    expect(item.lineTotal, 16.00);
  });

  test('Item maps link to their booking and convert back', () {
    expect(item.toMap(42), <String, Object?>{
      'booking_id': 42,
      'movie_id': 'nosferatu',
      'movie_title': 'Nosferatu',
      'ticket_price': 8.00,
      'quantity': 2,
    });
    final BookingItem restored = BookingItem.fromMap(item.toMap(42));
    expect(restored.movieId, 'nosferatu');
    expect(restored.movieTitle, 'Nosferatu');
    expect(restored.ticketPrice, 8.00);
    expect(restored.quantity, 2);
  });

  test('Whole-number SQLite prices become doubles', () {
    final Map<String, Object?> row = item.toMap(42);
    row['ticket_price'] = 8;
    final BookingItem restored = BookingItem.fromMap(row);
    expect(restored.ticketPrice, 8.0);
    expect(restored.ticketPrice, isA<double>());
  });
}
