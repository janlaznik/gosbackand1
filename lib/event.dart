class Event {
  final String title;
  final String location;
  final DateTime date;
  final String organizerName;
  final String region;
  final String description;
  final String? imageUrl;
  final String? price;     // SPREMEMBA: Tip je sedaj String
  final String? category;

  Event({
    required this.title,
    required this.location,
    required this.date,
    required this.organizerName,
    required this.region,
    required this.description,
    this.imageUrl,
    this.price,      // SPREMEMBA
    this.category,
  });
}
