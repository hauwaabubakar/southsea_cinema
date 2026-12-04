import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';

// Worksheet 5, Ex 5: the basket page ("MY ORDER").
// Worksheet 7, Ex 4: BUY TICKETS now SAVES a numbered booking in SQLite, and
// the page lists past bookings underneath.
//
// It is stateful because the page changes while it is used: tickets are
// removed, bookings load, and messages appear. setState redraws it.
class BasketScreen extends StatefulWidget {
  const BasketScreen({super.key});

  @override
  State<BasketScreen> createState() {
    return _BasketScreenState();
  }
}

class _BasketScreenState extends State<BasketScreen> {
  // Column widths, shared by the heading row and every ticket row so the
  // three columns (Item, Details, Price) line up exactly.
  static const double _itemColumnWidth = 80.0;
  static const double _priceColumnWidth = 64.0;
  static const double _deleteColumnWidth = 56.0;

  // Shown after buying ("Booking 1004 saved") or if saving fails.
  String _confirmationMessage = '';

  // Worksheet 7: the past bookings, with the same three state variables the
  // home page uses for its films.
  List<Booking> _bookings = [];
  bool _bookingsLoading = true;
  String _bookingsError = '';

  // Called once when the page is created. It stays synchronous: it only
  // STARTS the loading method.
  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  // Reads every saved booking from SQLite (highest number first).
  Future<void> _loadBookings() async {
    // try runs code that might fail. If it throws, catch runs instead.
    try {
      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      // mounted is true while the page is still on screen. After an await,
      // the customer may have left, so check before calling setState.
      if (!mounted) {
        return;
      }
      setState(() {
        _bookings = bookings;
        _bookingsLoading = false;
        _bookingsError = '';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _bookingsError = 'Could not load bookings: $error';
        _bookingsLoading = false;
      });
    }
  }

  // Flattens the basket into one line of text, e.g.
  // "2 x The Odyssey, 1 x The Conjuring 2". join glues the parts together
  // with a separator. (This is different from the path join in the
  // database helper.)
  String _buildSummary(List<BasketItem> items) {
    final List<String> parts = [];
    for (final BasketItem item in items) {
      parts.add('${item.quantity} x ${item.movie.title}');
    }
    return parts.join(', ');
  }

  // Formats a date for display, e.g. "04/11/2026 16:24".
  // padLeft(2, '0') gives each part two digits, so 5 past 9 shows as 09:05.
  String _formatDate(DateTime now) {
    final String day = now.day.toString().padLeft(2, '0');
    final String month = now.month.toString().padLeft(2, '0');
    final String hour = now.hour.toString().padLeft(2, '0');
    final String minute = now.minute.toString().padLeft(2, '0');
    return '$day/$month/${now.year} $hour:$minute';
  }

  // Saves the booking FIRST, and only then clears the basket. If saving
  // fails, the basket is kept so the customer loses nothing.
  Future<void> _checkout(
      BasketRepository basket, List<BasketItem> items) async {
    // Prepare everything before the database work starts.
    final String summary = _buildSummary(items);
    final double total = basket.getTotalDue();
    final String date = _formatDate(DateTime.now());

    try {
      final CinemaDatabase database = CinemaDatabase.instance;
      final int bookingNumber = await database.getNextBookingNumber();
      final Booking booking = Booking(
        bookingNumber: bookingNumber,
        summary: summary,
        total: total,
        date: date,
      );

      await database.insertBooking(booking, basketItems: items);
      basket.clear();
      if (!mounted) {
        return;
      }
      setState(() {
        _confirmationMessage = 'Booking $bookingNumber saved';
      });
      // Reload the list, so the new booking appears at the top.
      await _loadBookings();
    } catch (error) {
      // Never leave a catch around a database write empty. Show the
      // problem, and the basket stays untouched.
      if (!mounted) {
        return;
      }
      setState(() {
        _confirmationMessage = 'Could not save your booking: $error';
      });
    }
  }

  // What the page shows when the basket has nothing in it.
  Widget _buildEmptyState() {
    final Color color = Theme.of(context).colorScheme.onSurfaceVariant;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0),
        child: Text(
          'Your basket is empty',
          style: TextStyle(fontSize: 16, color: color),
        ),
      ),
    );
  }

  // The heading row: Item, Details and Price.
  Widget _buildHeadingRow() {
    final TextStyle headingStyle = TextStyle(
      color: Theme.of(context).colorScheme.onSurface,
      fontWeight: FontWeight.bold,
      fontSize: 16,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          SizedBox(
            width: _itemColumnWidth,
            child: Text('Item', style: headingStyle),
          ),
          // Details takes all the space that is left over.
          Expanded(
            child: Text('Details', style: headingStyle),
          ),
          SizedBox(
            width: _priceColumnWidth,
            child: Text(
              'Price',
              style: headingStyle,
              textAlign: TextAlign.right,
            ),
          ),
          // An empty box the same width as the delete button column.
          SizedBox(width: _deleteColumnWidth),
        ],
      ),
    );
  }

  // One row in the basket: "2 Tickets" in blue, the details, the price,
  // and a blue delete button with a white bin icon.
  Widget _buildLineItem(BasketRepository basket, BasketItem item, int index) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    // "1 Ticket" for one, "2 Tickets" for more.
    final String ticketWord;
    if (item.quantity == 1) {
      ticketWord = 'Ticket';
    } else {
      ticketWord = 'Tickets';
    }

    // Quantity and ticket type on the first line, then the film in capitals,
    // its screening time and the room, as in the worksheet screenshot.
    final String details = '${item.quantity} Standard\n'
        '${item.movie.title.toUpperCase()}, '
        '${item.movie.screeningTime}, Southsea Cinema Room';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        // Line everything up at the top of the row.
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _itemColumnWidth,
            child: Text(
              '${item.quantity} $ticketWord',
              style: TextStyle(
                color: colors.secondary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          Expanded(
            child: Text(
              details,
              style: TextStyle(color: colors.onSurface, fontSize: 16),
            ),
          ),
          SizedBox(
            width: _priceColumnWidth,
            // lineTotal comes from BasketItem: price x quantity.
            child: Text(
              '£${item.lineTotal.toStringAsFixed(2)}',
              textAlign: TextAlign.right,
              style: TextStyle(color: colors.onSurface, fontSize: 16),
            ),
          ),
          SizedBox(
            width: _deleteColumnWidth,
            child: Padding(
              padding: const EdgeInsets.only(left: 8.0),
              // The Container paints the themed square behind the icon.
              child: Container(
                color: colors.primary,
                child: IconButton(
                  // A Key lets a test pick out this exact button.
                  key: Key('delete_item_$index'),
                  icon: Icon(
                    Icons.delete_outline,
                    color: colors.onPrimary,
                  ),
                  onPressed: () {
                    // Remove this line from the basket, then redraw.
                    setState(() {
                      basket.removeItem(index);
                    });
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // A reusable row with a label on the left and a value on the right.
  // The final total is shown bold and larger (emphasise: true).
  Widget _buildTotalRow(String label, String value, {bool emphasise = false}) {
    final Color color = Theme.of(context).colorScheme.onSurface;
    final TextStyle style;
    if (emphasise) {
      style = TextStyle(
        color: color,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      );
    } else {
      style = TextStyle(color: color, fontSize: 16);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        // Pushes the label to the far left and the value to the far right.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }

  // What the page shows when the basket has tickets in it.
  // The widgets are collected into a list, then returned in one Column.
  Widget _buildBasketList(BasketRepository basket, List<BasketItem> items) {
    final List<Widget> children = [];

    children.add(
      Text(
        'MY ORDER',
        style: cinemaHeaderStyle.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
    children.add(_buildHeadingRow());

    // One row for every line in the basket.
    for (int index = 0; index < items.length; index++) {
      final BasketItem item = items[index];
      children.add(_buildLineItem(basket, item, index));
    }

    // The summary: the service charge, then the total due.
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
        '£${basket.getTotalDue().toStringAsFixed(2)}',
        emphasise: true,
      ),
    );
    children.add(const SizedBox(height: 24));

    // The two buttons: one at each end of the row.
    children.add(
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          PrimaryButton(
            label: 'UPDATE ORDER',
            onPressed: () {
              // Go back to the film list so the customer can change their
              // tickets. popUntil removes pages until the first one (the
              // home page) is showing.
              Navigator.popUntil(context, (Route<dynamic> route) {
                return route.isFirst;
              });
            },
          ),
          PrimaryButton(
            label: 'BUY TICKETS',
            // Worksheet 7: the callback starts _checkout, which handles its
            // own waiting and its own errors.
            onPressed: () {
              _checkout(basket, items);
            },
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  // One saved booking: number and total on the first row, then the summary
  // and the date.
  Widget _buildBookingCard(Booking booking) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Card(
      color: colors.surface,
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
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '£${booking.total.toStringAsFixed(2)}',
                  style: TextStyle(color: colors.onSurface),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              booking.summary,
              style: TextStyle(color: colors.onSurface),
            ),
            if (booking.items.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final BookingItem item in booking.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.quantity} tickets: ${item.movieTitle}',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        item.screeningTime,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      Text(
                        'Unit price: £${item.unitPrice.toStringAsFixed(2)}',
                        style: TextStyle(color: colors.onSurface),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 4),
            Text(
              booking.date,
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // The "PAST BOOKINGS" section under the basket. It chooses between four
  // states: loading, error, empty, or the list of cards. The cards are
  // placed straight into this page's Column, because the whole page already
  // scrolls.
  Widget _buildPastBookings() {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<Widget> children = [];

    children.add(
      Text(
        'PAST BOOKINGS',
        style: cinemaHeaderStyle.copyWith(color: colors.onSurface),
      ),
    );
    children.add(const SizedBox(height: 12));

    if (_bookingsLoading) {
      children.add(const Center(child: CircularProgressIndicator()));
    } else if (_bookingsError.isNotEmpty) {
      children.add(Text(_bookingsError));
    } else if (_bookings.isEmpty) {
      children.add(
        Text(
          'No bookings yet',
          style: TextStyle(fontSize: 16, color: colors.onSurfaceVariant),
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
    // Ask the shared basket for its contents every time the page is drawn.
    final BasketRepository basket = BasketRepository.instance;
    final List<BasketItem> items = basket.getItems();

    // Decide what to show: the empty message, or the list of tickets.
    final Widget content;
    if (items.isEmpty) {
      content = _buildEmptyState();
    } else {
      content = _buildBasketList(basket, items);
    }

    // The whole page, top to bottom: the basket, any message, then the past
    // bookings.
    final List<Widget> pageChildren = [];
    pageChildren.add(content);

    // The message shows whether saving worked or failed. A failed save
    // keeps the tickets in the basket, so the message must show then too.
    if (_confirmationMessage.isNotEmpty) {
      pageChildren.add(const SizedBox(height: 12));
      pageChildren.add(
        Text(
          _confirmationMessage,
          style: TextStyle(
            color: Theme.of(context).colorScheme.tertiary,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    pageChildren.add(const SizedBox(height: 32));
    pageChildren.add(_buildPastBookings());

    return Scaffold(
      appBar: AppBar(title: const Text(appTitle)),
      drawer: const NavDrawer(),
      // Scrolls, so a long basket and the past bookings stay reachable.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: pageChildren,
        ),
      ),
    );
  }
}
