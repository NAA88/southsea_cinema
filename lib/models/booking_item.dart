class BookingItem {
  final String movieId;
  final String movieTitle;
  final double ticketPrice;
  final int quantity;

  const BookingItem({
    required this.movieId,
    required this.movieTitle,
    required this.ticketPrice,
    required this.quantity,
  });

  double get lineTotal {
    return ticketPrice * quantity;
  }

  Map<String, Object?> toMap(int bookingId) {
    return <String, Object?>{
      'booking_id': bookingId,
      'movie_id': movieId,
      'movie_title': movieTitle,
      'ticket_price': ticketPrice,
      'quantity': quantity,
    };
  }

  factory BookingItem.fromMap(Map<String, Object?> map) {
    final String movieId = map['movie_id'] as String;
    final String movieTitle = map['movie_title'] as String;
    final num priceNumber = map['ticket_price'] as num;
    final double ticketPrice = priceNumber.toDouble();
    final int quantity = map['quantity'] as int;

    return BookingItem(
      movieId: movieId,
      movieTitle: movieTitle,
      ticketPrice: ticketPrice,
      quantity: quantity,
    );
  }
}
