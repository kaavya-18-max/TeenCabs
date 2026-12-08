import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/session_data.dart';

enum PlaceIllustrationType {
  marinaBeach,
  besantNagar,
  kapaleeshwarar,
  semmozhiPoonga,
  phoenixMall,
  guindyPark,
  dakshinachitra,
}

class ChennaiPlace {
  final String id;
  final String name;
  final String area;
  final String category;
  final String shortInfo;
  final String bestTime;
  final double lat;
  final double lng;
  final String imageUrl;
  final PlaceIllustrationType illustrationType;

  const ChennaiPlace({
    required this.id,
    required this.name,
    required this.area,
    required this.category,
    required this.shortInfo,
    required this.bestTime,
    required this.lat,
    required this.lng,
    required this.imageUrl,
    required this.illustrationType,
  });

  double distanceKmFrom(double fromLat, double fromLng) {
    final meters = Geolocator.distanceBetween(fromLat, fromLng, lat, lng);
    return meters / 1000.0;
  }

  String formattedDistanceFrom(double fromLat, double fromLng) {
    final km = distanceKmFrom(fromLat, fromLng);
    if (km < 1.0) {
      return '${(km * 1000).round()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  int estimatedMinutesFrom(double fromLat, double fromLng) {
    final km = distanceKmFrom(fromLat, fromLng);
    final mins = (km / 26.0 * 60).round();
    return mins < 5 ? 5 : mins;
  }
}

const List<ChennaiPlace> kChennaiFamousPlaces = [
  ChennaiPlace(
    id: 'marina_beach',
    name: 'Marina Beach',
    area: 'Triplicane, Chennai',
    category: 'Coastline',
    shortInfo:
        'Stretching 13 km along the Bay of Bengal, Marina Beach is India\'s longest urban shoreline. Famous for its historic lighthouse, evening sea breeze, and vibrant promenade.',
    bestTime: '5:30 AM - 8:00 AM or 4:30 PM - 7:30 PM',
    lat: 13.0500,
    lng: 80.2824,
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Marina_Beach_in_Chennai.jpg?width=800',
    illustrationType: PlaceIllustrationType.marinaBeach,
  ),
  ChennaiPlace(
    id: 'elliots_beach',
    name: "Elliot's Beach",
    area: 'Besant Nagar, Chennai',
    category: 'Hangout Spot',
    shortInfo:
        'A calmer stretch of coast in Besant Nagar known for the iconic Karl Schmidt Memorial, cozy cafes along 2nd Avenue, and relaxed evening walks.',
    bestTime: '4:30 PM - 8:30 PM',
    lat: 12.9989,
    lng: 80.2718,
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Besant_Nagar_Beach.jpg?width=800',
    illustrationType: PlaceIllustrationType.besantNagar,
  ),
  ChennaiPlace(
    id: 'kapaleeshwarar_temple',
    name: 'Kapaleeshwarar Temple',
    area: 'Mylapore, Chennai',
    category: 'Heritage',
    shortInfo:
        'A 7th-century Dravidian architectural marvel in the heart of Mylapore, featuring a towering sculpted gopuram, sacred temple tank, and bustling cultural streets.',
    bestTime: '6:00 AM - 12:00 PM or 4:00 PM - 8:30 PM',
    lat: 13.0338,
    lng: 80.2697,
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Kapaleeswarar_Temple,_Mylapore,_Chennai.jpg?width=800',
    illustrationType: PlaceIllustrationType.kapaleeshwarar,
  ),
  ChennaiPlace(
    id: 'semmozhi_poonga',
    name: 'Semmozhi Poonga',
    area: 'Cathedral Road, Chennai',
    category: 'Botanical Park',
    shortInfo:
        'A lush 20-acre botanical garden in central Chennai housing over 500 plant species, shaded walking trails, themed gardens, and a tranquil pond.',
    bestTime: '10:00 AM - 6:00 PM (Closed Tuesdays)',
    lat: 13.0521,
    lng: 80.2519,
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Semmozhi_Poonga.jpg?width=800',
    illustrationType: PlaceIllustrationType.semmozhiPoonga,
  ),
  ChennaiPlace(
    id: 'phoenix_marketcity',
    name: 'Phoenix Marketcity',
    area: 'Velachery, Chennai',
    category: 'Mall & Hangout',
    shortInfo:
        'One of Chennai\'s largest lifestyle destinations with an open courtyard, multiplex cinema, gaming zones, bookstores, and diverse dining spots.',
    bestTime: '11:00 AM - 9:30 PM',
    lat: 12.9916,
    lng: 80.2165,
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Phoenix_Market_City_Chennai_(8494782733).jpg?width=800',
    illustrationType: PlaceIllustrationType.phoenixMall,
  ),
  ChennaiPlace(
    id: 'guindy_national_park',
    name: 'Guindy National Park',
    area: 'Guindy, Chennai',
    category: 'Nature',
    shortInfo:
        'One of the smallest national parks in India nestled right inside the city, home to blackbucks, spotted deer, shaded forest trails, and the Children\'s Park.',
    bestTime: '9:00 AM - 5:00 PM (Closed Tuesdays)',
    lat: 13.0050,
    lng: 80.2377,
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Guindy_National_Park,_Chennai.jpg?width=800',
    illustrationType: PlaceIllustrationType.guindyPark,
  ),
  ChennaiPlace(
    id: 'dakshinachitra',
    name: 'DakshinaChitra',
    area: 'Muttukadu, ECR',
    category: 'Art & Culture',
    shortInfo:
        'A living-history museum along the East Coast Road showcasing authentic South Indian heritage homes, pottery workshops, folk performances, and craft studios.',
    bestTime: '10:00 AM - 6:00 PM (Closed Tuesdays)',
    lat: 12.8239,
    lng: 80.2449,
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Ilkal_Weaver%27s_House,_DakshinaChitra.jpg?width=800',
    illustrationType: PlaceIllustrationType.dakshinachitra,
  ),
];

class PlaceEntry {
  final String label;
  final String address;
  final double lat;
  final double lng;
  final bool isSaved;

  const PlaceEntry({
    required this.label,
    required this.address,
    required this.lat,
    required this.lng,
    this.isSaved = false,
  });

  UserCoord get coord => UserCoord(lat: lat, lng: lng);

  String distanceFrom(double fromLat, double fromLng) {
    final km = Geolocator.distanceBetween(fromLat, fromLng, lat, lng) / 1000.0;
    if (km < 1.0) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  Map<String, dynamic> toMap() => {
        'label': label,
        'address': address,
        'lat': lat,
        'lng': lng,
        'isSaved': isSaved,
      };

  factory PlaceEntry.fromMap(Map<String, dynamic> map) => PlaceEntry(
        label: (map['label'] ?? '').toString(),
        address: (map['address'] ?? '').toString(),
        lat: (map['lat'] as num?)?.toDouble() ?? 13.0827,
        lng: (map['lng'] as num?)?.toDouble() ?? 80.2707,
        isSaved: map['isSaved'] == true,
      );
}

/// Manages Saved Places & Recently Booked Places in memory + Firestore.
class PlacesMemoryStore {
  static final PlacesMemoryStore _instance = PlacesMemoryStore._internal();
  factory PlacesMemoryStore() => _instance;
  PlacesMemoryStore._internal();

  bool _loaded = false;

  final List<PlaceEntry> savedPlaces = [
    const PlaceEntry(
      label: 'Express Avenue Mall',
      address: 'Express Estate, Royapettah, Chennai',
      lat: 13.0588,
      lng: 80.2641,
      isSaved: true,
    ),
  ];

  final List<PlaceEntry> recentPlaces = [
    const PlaceEntry(
      label: 'City Centre Mall',
      address: 'Dr. Radhakrishnan Salai, Mylapore, Chennai',
      lat: 13.0431,
      lng: 80.2588,
    ),
    const PlaceEntry(
      label: 'Central Metro Station',
      address: 'Poongavanapuram, Chennai Central',
      lat: 13.0827,
      lng: 80.2707,
    ),
    const PlaceEntry(
      label: 'Anna Nagar Tower Park',
      address: '2nd Avenue, Anna Nagar, Chennai',
      lat: 13.0850,
      lng: 80.2101,
    ),
  ];

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) return;
      if (data['saved_places'] is List) {
        final list = (data['saved_places'] as List)
            .whereType<Map>()
            .map((m) => PlaceEntry.fromMap(Map<String, dynamic>.from(m)))
            .toList();
        if (list.isNotEmpty) {
          savedPlaces
            ..clear()
            ..addAll(list);
        }
      }
      if (data['recent_places'] is List) {
        final list = (data['recent_places'] as List)
            .whereType<Map>()
            .map((m) => PlaceEntry.fromMap(Map<String, dynamic>.from(m)))
            .toList();
        if (list.isNotEmpty) {
          recentPlaces
            ..clear()
            ..addAll(list);
        }
      }
    } catch (_) {}
  }

  Future<void> addSavedPlace(PlaceEntry entry) async {
    savedPlaces.removeWhere((p) => p.label.toLowerCase() == entry.label.toLowerCase());
    savedPlaces.insert(
      0,
      PlaceEntry(
        label: entry.label,
        address: entry.address,
        lat: entry.lat,
        lng: entry.lng,
        isSaved: true,
      ),
    );
    await _syncToFirestore();
  }

  Future<void> removeSavedPlace(String label) async {
    savedPlaces.removeWhere((p) => p.label == label);
    await _syncToFirestore();
  }

  Future<void> recordRecentBooking(PlaceEntry entry) async {
    recentPlaces.removeWhere((p) => p.label.toLowerCase() == entry.label.toLowerCase());
    recentPlaces.insert(0, entry);
    if (recentPlaces.length > 6) {
      recentPlaces.removeRange(6, recentPlaces.length);
    }
    await _syncToFirestore();
  }

  Future<void> _syncToFirestore() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'saved_places': savedPlaces.map((e) => e.toMap()).toList(),
        'recent_places': recentPlaces.map((e) => e.toMap()).toList(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }
}
