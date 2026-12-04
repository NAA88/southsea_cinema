import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/widgets/cinema_button.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

class BasketView extends StatefulWidget {
  const BasketView({super.key});

  @override
  State<BasketView> createState() {
    return _BasketViewState();
  }
}

class _BasketViewState extends State<BasketView> {
  String _confirmationMessage = '';
  List<Booking> _bookings = [];
  bool _loadingBookings = true;
  String _bookingsError = '';

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      if (!mounted) {
        return;
      }
      setState(() {
        _bookings = bookings;
        _loadingBookings = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _bookingsError = 'Could not load past bookings: $error';
        _loadingBookings = false;
      });
    }
  }

  String _buildSummary(List<BasketItem> items) {
    final List<String> parts = [];
    for (final BasketItem item in items) {
      parts.add('${item.quantity} x ${item.movie.title}');
    }
    return parts.join(', ');
  }

  String _formatDate(DateTime now) {
    final String day = now.day.toString().padLeft(2, '0');
    final String month = now.month.toString().padLeft(2, '0');
    final String hour = now.hour.toString().padLeft(2, '0');
    final String minute = now.minute.toString().padLeft(2, '0');
    return '$day/$month/${now.year} $hour:$minute';
  }

  Future<void> _checkout(
    BasketRepository basket,
    List<BasketItem> items,
  ) async {
    final String summary = _buildSummary(items);
    final double total = basket.getTotal();
    final String date = _formatDate(DateTime.now());
    final List<BookingItem> bookingItems = [];
    for (final BasketItem item in items) {
      bookingItems.add(
        BookingItem(
          movieId: item.movie.id,
          movieTitle: item.movie.title,
          ticketPrice: item.movie.ticketPrice,
          quantity: item.quantity,
        ),
      );
    }

    try {
      final CinemaDatabase database = CinemaDatabase.instance;
      final int bookingNumber = await database.getNextBookingNumber();
      final Booking booking = Booking(
        bookingNumber: bookingNumber,
        summary: summary,
        total: total,
        date: date,
        items: bookingItems,
      );
      await database.insertBooking(booking);
      basket.clear();
      if (!mounted) {
        return;
      }
      setState(() {
        _confirmationMessage =
            'Thank you, booking $bookingNumber is confirmed.';
      });
      await _loadBookings();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _confirmationMessage = 'Could not save your booking: $error';
      });
    }
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 32.0),
        child: Text('Your basket is empty', style: cinemaMutedStyle),
      ),
    );
  }

  Widget _buildHeaderRow() {
    const TextStyle headerStyle = TextStyle(fontWeight: FontWeight.bold);

    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text('Item', style: headerStyle)),
          Expanded(child: Text('Details', style: headerStyle)),
          Text('Price', style: headerStyle),
          SizedBox(width: 56),
        ],
      ),
    );
  }

  Widget _buildLineItem(BasketRepository basket, BasketItem item, int index) {
    final String ticketWord;
    if (item.quantity == 1) {
      ticketWord = 'Ticket';
    } else {
      ticketWord = 'Tickets';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              '${item.quantity} $ticketWord',
              style: const TextStyle(
                color: cinemaBrand,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(
              '${item.quantity} Standard\n'
              '${item.movie.title.toUpperCase()}, '
              '${item.movie.screeningTime}, $filmVenue',
              style: cinemaBodyStyle,
            ),
          ),
          Text(
            '£${item.lineTotal.toStringAsFixed(2)}',
            style: cinemaBodyStyle,
          ),
          const SizedBox(width: 8),
          IconButton(
            key: Key('delete-${item.movie.id}'),
            icon: const Icon(Icons.delete_outline, color: cinemaFontWhite),
            style: IconButton.styleFrom(
              backgroundColor: cinemaBrand,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
            ),
            onPressed: () {
              setState(() {
                basket.removeItem(index);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(String label, String value, {bool emphasise = false}) {
    final TextStyle style;
    if (emphasise) {
      style = cinemaHeaderStyle;
    } else {
      style = cinemaBodyStyle;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }

  Widget _buildBasketList(BasketRepository basket, List<BasketItem> items) {
    final List<Widget> children = [];

    children.add(const Text('MY ORDER', style: cinemaHeaderStyle));
    children.add(const SizedBox(height: 16));
    children.add(_buildHeaderRow());

    for (int index = 0; index < items.length; index++) {
      final BasketItem item = items[index];
      children.add(_buildLineItem(basket, item, index));
    }

    children.add(const SizedBox(height: 16));
    children.add(
      _buildTotalRow(
        'Service Charge',
        '£${basket.getServiceCharge().toStringAsFixed(2)}',
      ),
    );
    children.add(
      _buildTotalRow(
        'Total Due',
        '£${basket.getTotal().toStringAsFixed(2)}',
        emphasise: true,
      ),
    );
    children.add(const SizedBox(height: 24));

    children.add(
      Align(
        alignment: Alignment.centerRight,
        child: CinemaButton(
          label: 'BUY TICKETS',
          onPressed: () {
            _checkout(basket, items);
          },
        ),
      ),
    );

    if (_confirmationMessage.isNotEmpty) {
      children.add(const SizedBox(height: 12));
      children.add(
        Text(
          _confirmationMessage,
          style: const TextStyle(color: cinemaBrand),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildBookingCard(Booking booking) {
    final List<Widget> itemDetails = [];
    if (booking.items.isEmpty) {
      itemDetails.add(Text(booking.summary, style: cinemaBodyStyle));
    } else {
      for (final BookingItem item in booking.items) {
        itemDetails.add(
          Text(
            '${item.quantity} x ${item.movieTitle} '
            'at £${item.ticketPrice.toStringAsFixed(2)} each: '
            '£${item.lineTotal.toStringAsFixed(2)}',
            style: cinemaBodyStyle,
          ),
        );
      }
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Booking #${booking.bookingNumber}',
                  style: const TextStyle(
                    color: cinemaBrand,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '£${booking.total.toStringAsFixed(2)}',
                  style: cinemaBodyStyle,
                ),
              ],
            ),
            const SizedBox(height: 4),
            ...itemDetails,
            const SizedBox(height: 4),
            Text(booking.date, style: cinemaMutedStyle),
          ],
        ),
      ),
    );
  }

  Widget _buildPastBookings() {
    final List<Widget> children = [];
    children.add(const Text('PAST BOOKINGS', style: cinemaHeaderStyle));
    children.add(const SizedBox(height: 8));

    if (_loadingBookings) {
      children.add(const Center(child: CircularProgressIndicator()));
    } else if (_bookingsError.isNotEmpty) {
      children.add(Text(_bookingsError, style: cinemaBodyStyle));
    } else if (_bookings.isEmpty) {
      children.add(
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16.0),
          child: Text('No past bookings yet', style: cinemaMutedStyle),
        ),
      );
    } else {
      for (final Booking booking in _bookings) {
        children.add(_buildBookingCard(booking));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) {
    final BasketRepository basket = BasketRepository.instance;
    final List<BasketItem> items = basket.getItems();

    final Widget content;
    if (items.isEmpty) {
      if (_confirmationMessage.isNotEmpty) {
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildEmptyState(),
            const SizedBox(height: 12),
            Text(
              _confirmationMessage,
              style: const TextStyle(color: cinemaBrand),
            ),
          ],
        );
      } else {
        content = _buildEmptyState();
      }
    } else {
      content = _buildBasketList(basket, items);
    }

    return Scaffold(
      appBar: AppBar(title: const Text(appTitle)),
      drawer: const NavDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            content,
            const SizedBox(height: 32),
            _buildPastBookings(),
          ],
        ),
      ),
    );
  }
}
