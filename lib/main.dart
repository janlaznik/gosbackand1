import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:untitled/add_event_screen.dart';
import 'package:untitled/auth_screen.dart';
import 'package:untitled/event.dart';
import 'package:untitled/event_detail_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Event App',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const EventListScreen(),
    );
  }
}

class EventListScreen extends StatefulWidget {
  const EventListScreen({super.key});

  @override
  State<EventListScreen> createState() => _EventListScreenState();
}

class _EventListScreenState extends State<EventListScreen> {
  final DatabaseReference _eventsRef = FirebaseDatabase.instance.ref('events');
  String? _selectedFilterRegion;

  final List<String> _regions = [
    'Vse regije', 'Pomurska', 'Podravska', 'Koroška', 'Savinjska', 'Zasavska', 'Posavska',
    'Jugovzhodna Slovenija', 'Osrednjeslovenska', 'Gorenjska', 'Primorsko-notranjska',
    'Goriška', 'Obalno-kraška'
  ];

  Widget _buildFilterButtons() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: _regions.map((region) {
          final isSelected = region == (_selectedFilterRegion ?? 'Vse regije');
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ElevatedButton(
              onPressed: () {
                setState(() {
                  _selectedFilterRegion = (region == 'Vse regije') ? null : region;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceVariant,
                foregroundColor: isSelected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              child: Text(region),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, userSnapshot) {
        final user = userSnapshot.data;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF301A4B), Color(0xFF231339)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: const Text('Events'),
              elevation: 0,
              backgroundColor: Colors.transparent,
            ),
            body: Column(
              children: [
                _buildFilterButtons(),
                Expanded(
                  child: StreamBuilder(
                    stream: _eventsRef.onValue,
                    builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                      if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (!snapshot.hasData || snapshot.data!.snapshot.value == null) return const Center(child: Text('No events found.'));

                      final Map<String, dynamic> data = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
                      List<Event> allEvents = data.entries.map((entry) {
                        final eventData = Map<String, dynamic>.from(entry.value);
                        
                        String? priceAsString;
                        if (eventData['price'] != null) {
                          priceAsString = eventData['price'].toString();
                        }

                        return Event(
                          title: eventData['title'] ?? '', 
                          location: eventData['location'] ?? '',
                          date: DateTime.parse(eventData['date']), 
                          organizerName: eventData['organizerName'] ?? 'Unknown',
                          region: eventData['region'] ?? 'N/A', 
                          description: eventData['description'] ?? '',
                          imageUrl: eventData['imageUrl'],
                          price: priceAsString,
                          category: eventData['category'] as String?,
                        );
                      }).toList();

                      final List<Event> filteredEvents = _selectedFilterRegion == null
                          ? allEvents
                          : allEvents.where((event) => event.region == _selectedFilterRegion).toList();

                      if (filteredEvents.isEmpty) return const Center(child: Text('No events found for this region.'));

                      return GridView.builder(
                        padding: const EdgeInsets.all(12.0),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 400,
                          childAspectRatio: 0.7,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filteredEvents.length,
                        itemBuilder: (context, index) {
                          final event = filteredEvents[index];
                          return EventCard(event: event);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton(
              tooltip: 'Add Event',
              onPressed: () async {
                if (user != null) {
                  Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AddEventScreen()));
                } else {
                  final bool? loggedIn = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (context) => const AuthScreen()),
                  );
                  if (loggedIn == true) {
                    Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AddEventScreen()));
                  }
                }
              },
              child: const Icon(Icons.add),
            ),
          ),
        );
      },
    );
  }
}

class EventCard extends StatelessWidget {
  final Event event;

  const EventCard({super.key, required this.event});

  // SPREMEMBA: Nova funkcija za logiko prikaza cene
  String _getPriceText(String? price) {
    if (price == null || price.isEmpty) {
      return 'Brezplačno';
    }
    // Preverimo, ali vnos vsebuje vsaj eno števko
    final bool containsDigit = RegExp(r'\d').hasMatch(price);
    if (!containsDigit) {
      return 'Brezplačno';
    }
    if (price == '0') {
      return 'Brezplačno';
    }
    return '$price €';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: const Color(0xFF3D2C5E).withOpacity(0.8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 4,
            child: event.imageUrl != null
                ? Image.network(event.imageUrl!, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.broken_image))
                : Container(color: Colors.grey[800], child: const Icon(Icons.event, size: 40)),
          ),
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (event.category != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.cyan, width: 1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(event.category!, style: const TextStyle(color: Colors.cyan, fontSize: 10)),
                        ),
                      const Spacer(),
                      // SPREMEMBA: Uporabimo novo funkcijo za prikaz cene
                      Text(
                        _getPriceText(event.price),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(event.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(event.description, style: TextStyle(fontSize: 12, color: Colors.grey[400]), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const Spacer(),
                  Row(children: [const Icon(Icons.calendar_today, size: 12), const SizedBox(width: 4), Text(DateFormat('dd.MM.yyyy HH:mm').format(event.date), style: const TextStyle(fontSize: 12))]),
                  const SizedBox(height: 4),
                  Row(children: [const Icon(Icons.location_on, size: 12), const SizedBox(width: 4), Expanded(child: Text(event.location, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))]),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => EventDetailScreen(event: event))),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyan.withOpacity(0.8),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Več informacij'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
