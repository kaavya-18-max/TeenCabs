import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../services/auth_service.dart';
import '../../services/session_data.dart';
import '../onboarding/pre_swipe_screen.dart';
import 'book_ride_location_screen.dart';
import 'chennai_places_data.dart';
import 'home_illustrations.dart';

// ── BRAND DESIGN TOKENS ─────────────────────────────────────
const Color kGreen = Color(0xFF024425);
const Color kDarkGreen = Color(0xFF003019);
const Color kGold = Color(0xFFD4A843);
const Color kAccentGold = Color(0xFFE1B878);
const Color kWhite = Color(0xFFFFFFFF);
const Color kOffWhite = Color(0xFFF7F9F7);
const Color kLightGrey = Color(0xFFF3F5F3);
const Color kBorderGrey = Color(0xFFE2E6E2);
const Color kTextGrey = Color(0xFF6E7870);
const Color kTextDark = Color(0xFF142018);
const Color kLightGreen = Color(0xFFE8F5E9);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  StreamSubscription<Position>? _positionSub;

  double _currentLat = 13.0827;
  double _currentLng = 80.2707;
  String _currentLocationLabel = 'Detecting location...';
  bool _hasLiveGps = false;
  int _selectedNavIndex = 0;

  @override
  void initState() {
    super.initState();
    PlacesMemoryStore().ensureLoaded();
    _startLiveLocationTracking();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _startLiveLocationTracking() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('Location Service OFF');

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        throw Exception('Permission Denied');
      }

      // Immediate fast fix
      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null) {
        await _applyPosition(lastPos);
      }

      final currentPos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 6));
      await _applyPosition(currentPos);

      // Continuous live stream so location adapts automatically whenever it changes
      await _positionSub?.cancel();
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen(
        (Position pos) => _applyPosition(pos),
        onError: (_) {},
      );
    } catch (_) {
      if (mounted && !_hasLiveGps) {
        setState(() {
          _currentLat = 13.0827;
          _currentLng = 80.2707;
          _currentLocationLabel = 'Chennai Central';
        });
      }
    }
  }

  Future<void> _applyPosition(Position pos) async {
    String address = '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
    try {
      final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude)
          .timeout(const Duration(seconds: 3));
      if (marks.isNotEmpty) {
        final p = marks.first;
        final parts = [p.subLocality, p.locality]
            .where((e) => e != null && e.trim().isNotEmpty)
            .toList();
        if (parts.isNotEmpty) {
          address = parts.join(', ');
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _hasLiveGps = true;
      _currentLat = pos.latitude;
      _currentLng = pos.longitude;
      _currentLocationLabel = address;
      SessionData().manualCoord = UserCoord(lat: pos.latitude, lng: pos.longitude);
      SessionData().pickupLabel = address;
    });
  }

  void _pickCurrentLocationOnMap() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MapSelectionPage(
          initialLocation: UserCoord(lat: _currentLat, lng: _currentLng),
          isPickup: true,
          onLocationSelected: (coord, address) {
            setState(() {
              _currentLat = coord.lat;
              _currentLng = coord.lng;
              _currentLocationLabel = address;
              SessionData().manualCoord = coord;
              SessionData().pickupLabel = address;
            });
          },
        ),
      ),
    );
  }

  void _openBookingFlow({
    String vehicle = 'Auto',
    String? destinationLabel,
    UserCoord? destinationCoord,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookRideLocationScreen(
          initialVehicle: vehicle,
          initialPickupLabel: _currentLocationLabel,
          initialPickupCoord: UserCoord(lat: _currentLat, lng: _currentLng),
          initialDestinationLabel: destinationLabel,
          initialDestinationCoord: destinationCoord,
        ),
      ),
    );
  }

  void _openBuddyGo() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PreSwipeScreen()),
    );
  }

  void _openPlaceDetails(ChennaiPlace place) {
    final distanceStr = place.formattedDistanceFrom(_currentLat, _currentLng);
    final mins = place.estimatedMinutesFrom(_currentLat, _currentLng);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: kWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: kBorderGrey, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 190,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      place.imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (ctx, child, progress) {
                        if (progress == null) return child;
                        return ChennaiPlaceIllustration(type: place.illustrationType, height: 190);
                      },
                      errorBuilder: (ctx, err, stack) =>
                          ChennaiPlaceIllustration(type: place.illustrationType, height: 190),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: kDarkGreen.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          place.category,
                          style: const TextStyle(
                            color: kAccentGold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              place.name,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kTextDark),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.place_outlined, size: 16, color: kTextGrey),
                const SizedBox(width: 4),
                Text(
                  place.area,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kTextGrey),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: kLightGreen,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kGreen.withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.near_me_rounded, size: 18, color: kWhite),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$distanceStr from your current location',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: kDarkGreen,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Approx. $mins min drive from $_currentLocationLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kGreen),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              place.shortInfo,
              style: const TextStyle(fontSize: 14, height: 1.5, color: kTextDark),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.schedule_rounded, size: 15, color: kGold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Best time: ${place.bestTime}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kTextGrey),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  _openBookingFlow(
                    vehicle: 'Auto',
                    destinationLabel: '${place.name}, ${place.area}',
                    destinationCoord: UserCoord(lat: place.lat, lng: place.lng),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kGreen,
                  foregroundColor: kWhite,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.directions_car_rounded, size: 20),
                label: const Text(
                  'Book Ride',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAccountSheet() {
    final user = FirebaseAuth.instance.currentUser;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: kWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(color: kBorderGrey, borderRadius: BorderRadius.circular(2)),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: kGreen,
                child: Icon(Icons.person_rounded, color: kWhite),
              ),
              title: Text(
                user?.displayName ?? 'TeenCabs Rider',
                style: const TextStyle(fontWeight: FontWeight.w800, color: kTextDark),
              ),
              subtitle: Text(
                user?.email ?? 'Signed in',
                style: const TextStyle(color: kTextGrey, fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetCtx);
                  await AuthService().signOut();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFC62828),
                  side: const BorderSide(color: Color(0xFFE57373)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openActivitySheet() {
    final recents = PlacesMemoryStore().recentPlaces;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: kWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(color: kBorderGrey, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const Text(
              'Activity',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: kTextDark),
            ),
            const SizedBox(height: 4),
            const Text(
              'Your recent rides & bookings',
              style: TextStyle(fontSize: 13, color: kTextGrey),
            ),
            const SizedBox(height: 14),
            if (recents.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No recent rides yet.', style: TextStyle(color: kTextGrey)),
                ),
              )
            else
              for (final entry in recents.take(4))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: kLightGreen,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.directions_car_rounded, color: kGreen, size: 20),
                  ),
                  title: Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: kTextDark),
                  ),
                  subtitle: Text(
                    entry.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: kTextGrey),
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      _openBookingFlow(
                        vehicle: 'Auto',
                        destinationLabel: '${entry.label}, ${entry.address}',
                        destinationCoord: entry.coord,
                      );
                    },
                    child: const Text(
                      'Rebook',
                      style: TextStyle(color: kGreen, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kWhite,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Rich Branded Dark-Green Hero Header
              SliverToBoxAdapter(child: _buildHeroHeader()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 115),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildForYouSection(),
                    const SizedBox(height: 28),
                    _buildFeaturesSection(),
                    const SizedBox(height: 28),
                    _buildExploreSection(),
                  ]),
                ),
              ),
            ],
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 18,
            child: _buildBottomNavPill(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kDarkGreen, kGreen],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Live Current Location on left + Teen Cabs Logo & Name on top right
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _pickCurrentLocationOnMap,
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: kWhite.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: kAccentGold.withValues(alpha: 0.4)),
                        ),
                        child: const Icon(Icons.my_location_rounded, color: kAccentGold, size: 17),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CURRENT LOCATION',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: kAccentGold.withValues(alpha: 0.85),
                              ),
                            ),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    _currentLocationLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: kWhite,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: kAccentGold),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Branding on top right: Logo on left, "Teen Cabs" on right
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/images/teen_cabs_logo.jpg',
                      width: 30,
                      height: 30,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Teen Cabs',
                    style: TextStyle(
                      color: kAccentGold,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Where to? Search Pill inside Hero
          GestureDetector(
            onTap: () => _openBookingFlow(vehicle: 'Auto'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: kWhite,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: kGreen, size: 24),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Where to?',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: kTextGrey,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: kLightGreen,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.schedule_rounded, size: 14, color: kGreen),
                        SizedBox(width: 5),
                        Text(
                          'Now',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kGreen),
                        ),
                      ],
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

  // ── "FOR YOU" SECTION (CAR, AUTO, BIKE) ─────────────────────

  Widget _buildForYouSection() {
    final services = [
      {'name': 'Car', 'tag': 'Comfy Ride'},
      {'name': 'Auto', 'tag': 'City Quick'},
      {'name': 'Bike', 'tag': 'Solo Fast'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'For you',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: kTextDark,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (int i = 0; i < services.length; i++) ...[
              Expanded(
                child: _buildServiceCard(
                  name: services[i]['name']!,
                  tag: services[i]['tag']!,
                ),
              ),
              if (i < services.length - 1) const SizedBox(width: 12),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildServiceCard({required String name, required String tag}) {
    return GestureDetector(
      onTap: () => _openBookingFlow(vehicle: name),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: kWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorderGrey),
          boxShadow: [
            BoxShadow(
              color: kDarkGreen.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              height: 54,
              alignment: Alignment.center,
              child: VehicleIllustration(vehicleType: name, size: 60),
            ),
            const SizedBox(height: 10),
            Text(
              name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: kTextDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tag,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: kTextGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── SUBHEADING + 3 FEATURES (NO TAGS, ONLY BUDDYGO ACTIVE) ──

  Widget _buildFeaturesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ways to Ride',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: kTextDark,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Signature TeenCabs experiences',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: kTextGrey,
          ),
        ),
        const SizedBox(height: 14),
        _buildFeatureTile(
          title: 'BuddyGo',
          subtitle: 'Match with a verified teen co-rider heading your way',
          illustrationType: FeatureIllustrationType.buddyGo,
          onTap: _openBuddyGo,
        ),
        const SizedBox(height: 12),
        _buildFeatureTile(
          title: 'Vibe With Your Atti',
          subtitle: 'Crew up with your squad and share one ride together',
          illustrationType: FeatureIllustrationType.atti,
          onTap: () {},
        ),
        const SizedBox(height: 12),
        _buildFeatureTile(
          title: 'Vibe With Routes',
          subtitle: 'Curated scenic & hangout paths across Chennai',
          illustrationType: FeatureIllustrationType.vibeRoutes,
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildFeatureTile({
    required String title,
    required String subtitle,
    required FeatureIllustrationType illustrationType,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorderGrey),
          boxShadow: [
            BoxShadow(
              color: kDarkGreen.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            FeatureIllustration(type: illustrationType, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: kTextDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: kTextGrey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: kLightGreen,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: kGreen),
            ),
          ],
        ),
      ),
    );
  }

  // ── EXPLORE CHENNAI (REAL PHOTOS) ───────────────────────────

  Widget _buildExploreSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Explore',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: kTextDark,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Famous places in Chennai',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: kTextGrey,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 236,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: kChennaiFamousPlaces.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, index) => _buildExploreCard(kChennaiFamousPlaces[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildExploreCard(ChennaiPlace place) {
    final distanceStr = place.formattedDistanceFrom(_currentLat, _currentLng);

    return GestureDetector(
      onTap: () => _openPlaceDetails(place),
      child: Container(
        width: 215,
        decoration: BoxDecoration(
          color: kWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kBorderGrey),
          boxShadow: [
            BoxShadow(
              color: kDarkGreen.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
              child: SizedBox(
                height: 130,
                width: 215,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      place.imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (ctx, child, progress) {
                        if (progress == null) return child;
                        return ChennaiPlaceIllustration(
                          type: place.illustrationType,
                          height: 130,
                          width: 215,
                        );
                      },
                      errorBuilder: (ctx, err, stack) => ChennaiPlaceIllustration(
                        type: place.illustrationType,
                        height: 130,
                        width: 215,
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: kDarkGreen.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.near_me_rounded, size: 11, color: kAccentGold),
                            const SizedBox(width: 4),
                            Text(
                              distanceStr,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: kWhite,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: kTextDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    place.area,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: kTextGrey),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        place.category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: kGreen,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Book ride',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: kGold,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 15, color: kGold),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── FLOATING BOTTOM NAVIGATION PILL ─────────────────────────

  Widget _buildBottomNavPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: kDarkGreen,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: kDarkGreen.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _navItem(
              index: 0,
              icon: Icons.home_rounded,
              label: 'Home',
              onTap: () {
                setState(() => _selectedNavIndex = 0);
                _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                );
              },
            ),
          ),
          Expanded(
            child: _navItem(
              index: 1,
              icon: Icons.receipt_long_rounded,
              label: 'Activity',
              onTap: () {
                setState(() => _selectedNavIndex = 1);
                _openActivitySheet();
              },
            ),
          ),
          Expanded(
            child: _navItem(
              index: 2,
              icon: Icons.person_rounded,
              label: 'Account',
              onTap: () {
                setState(() => _selectedNavIndex = 2);
                _openAccountSheet();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required int index,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final active = _selectedNavIndex == index;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: active ? kAccentGold : kWhite.withValues(alpha: 0.65)),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? kAccentGold : kWhite.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
