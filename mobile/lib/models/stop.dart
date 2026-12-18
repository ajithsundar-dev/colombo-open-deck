// Layer:   Model
// Purpose: A bus stop / attraction.

class Stop {
  const Stop({
    required this.id,
    required this.name,
    required this.category,
    required this.story,
    required this.lat,
    required this.lng,
    this.imageUrl,
    this.openingHours,
    this.entryFee,
    this.tips = const [],
  });

  final String id;
  final String name;
  final String category;
  final String story;
  final double lat;
  final double lng;
  final String? imageUrl;
  final String? openingHours;
  final String? entryFee;
  final List<String> tips;

  factory Stop.fromJson(Map<String, dynamic> json) => Stop(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        category: json['category'] as String? ?? 'landmark',
        story: json['story'] as String? ?? '',
        lat: (json['lat'] as num?)?.toDouble() ?? 0,
        lng: (json['lng'] as num?)?.toDouble() ?? 0,
        imageUrl: json['imageUrl'] as String?,
        openingHours: json['openingHours'] as String?,
        entryFee: json['entryFee'] as String?,
        tips: List<String>.from(json['tips'] as List? ?? const []),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'story': story,
        'lat': lat,
        'lng': lng,
        'imageUrl': imageUrl,
        'openingHours': openingHours,
        'entryFee': entryFee,
        'tips': tips,
      };
}
