class BookingItem {
  final int bookingId;
  final String movieId;
  final String movieTitle;
  final String screeningTime;
  final double unitPrice;
  final int quantity;

  const BookingItem({
    required this.bookingId,
    required this.movieId,
    required this.movieTitle,
    required this.screeningTime,
    required this.unitPrice,
    required this.quantity,
  });

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'booking_id': bookingId,
      'movie_id': movieId,
      'title': movieTitle,
      'screening_time': screeningTime,
      'unit_price': unitPrice,
      'quantity': quantity,
    };
  }

  factory BookingItem.fromMap(Map<String, Object?> map) {
    final num unitPriceNumber = map['unit_price'] as num;

    return BookingItem(
      bookingId: map['booking_id'] as int,
      movieId: map['movie_id'] as String,
      movieTitle: map['title'] as String,
      screeningTime: map['screening_time'] as String,
      unitPrice: unitPriceNumber.toDouble(),
      quantity: map['quantity'] as int,
    );
  }
}
