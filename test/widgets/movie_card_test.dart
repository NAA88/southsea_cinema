import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/views/movie_listing.dart';
import 'package:southsea_cinema/widgets/cinema_button.dart';
import 'package:southsea_cinema/widgets/movie_card.dart';

const Movie testMovie = Movie(
  id: 'nosferatu',
  title: 'Nosferatu',
  synopsis: 'A gothic tale.',
  ageRating: '18',
  screeningTime: 'Sunday 18 Oct 2026, 14:00',
  ticketPrice: 8.00,
  posterPath: 'assets/images/nosferatu.jpg',
);

void main() {
  Widget buildCard() {
    return const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: MovieCard(movie: testMovie)),
      ),
    );
  }

  testWidgets('MovieCard shows the film details', (WidgetTester tester) async {
    await tester.pumpWidget(buildCard());

    expect(find.text('NOSFERATU'), findsOneWidget);
    expect(find.text('(18)'), findsOneWidget);
    expect(find.text('A gothic tale.'), findsOneWidget);
    expect(find.text('Sunday 18 Oct 2026, 14:00'), findsOneWidget);
  });

  testWidgets('BOOK TICKETS opens the listing for that film',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildCard());

    await tester.tap(find.widgetWithText(CinemaButton, 'BOOK TICKETS'));
    await tester.pumpAndSettle();

    expect(find.byType(MovieListing), findsOneWidget);
    expect(find.text('NOSFERATU (18)'), findsOneWidget);
  });
}
