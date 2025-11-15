import 'package:flutter/material.dart';
import 'package:untitled/event.dart';

class EventDetailScreen extends StatelessWidget {
  final Event event;

  const EventDetailScreen({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(event.title),
      ),
      body: SingleChildScrollView( // Dodan SingleChildScrollView
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SPREMEMBA: Prikaz slike, če obstaja
              if (event.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8.0),
                  child: Image.network(
                    event.imageUrl!,
                    width: double.infinity,
                    height: 250,
                    fit: BoxFit.cover,
                    // Prikaz nalaganja med prenosom slike
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    },
                    // Prikaz napake, če se slika ni mogla naložiti
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(Icons.broken_image, size: 100);
                    },
                  ),
                ),
              if (event.imageUrl != null) const SizedBox(height: 16),

              Text('Region: ${event.region}', style: const TextStyle(fontStyle: FontStyle.italic)),
              const SizedBox(height: 8),
              Text('Location: ${event.location}', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('Date: ${event.date.toIso8601String().split('T')[0]}', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              const Text('Description:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(event.description),
              const SizedBox(height: 24),
              Text('Organizer: ${event.organizerName}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
