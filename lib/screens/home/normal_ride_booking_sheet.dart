import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../services/location_service.dart';
import '../../services/session_data.dart';
import 'home_illustrations.dart';

const Color _kGreen = Color(0xFF024425);
const Color _kDarkGreen = Color(0xFF003019);
const Color _kGold = Color(0xFFD4A843);
const Color _kWhite = Color(0xFFFFFFFF);
const Color _kOffWhite = Color(0xFFF7F9F7);
const Color _kLightGrey = Color(0xFFF3F5F3);
const Color _kBorderGrey = Color(0xFFE2E6E2);
const Color _kTextGrey = Color(0xFF6E7870);
const Color _kTextDark = Color(0xFF142018);
const Color _kLightGreen = Color(0xFFE8F5E9);

class NormalRideBookingSheet extends StatefulWidget {
  final String initialVehicle;
  final String? initialPickupLabel;
  final UserCoord? initialPickupCoord;
  final String? initialDestinationLabel;
  final UserCoord? initialDestinationCoord;

  const NormalRideBookingSheet({
    super.key,
    this.initialVehicle = 'Car',
    this.initialPickupLabel,
    this.initialPickupCoord,
    this.initialDestinationLabel,
    this.initialDestinationCoord,
  });

  @override
  State<NormalRideBookingSheet> createState() => _NormalRideBookingSheetState();
}

class _NormalRideBookingSheetState extends State<NormalRideBookingSheet> {
  final LocationService _locationSvc = LocationService();
  final TextEditingController _pickupCtrl = TextEditingController();
  final TextEditingController _destCtrl = TextEditingController();
  final FocusNode _pickupFocus = FocusNode();
  final FocusNode _destFocus = FocusNode();

  late String _selectedVehicle;
  UserCoord? _pickupCoord;
  UserCoord? _destCoord;
  String _activeField = 'pickup';
  List<Map<String, dynamic>> _suggestions = [];
  bool _locatingPickup = false;
  bool _isBooking = false;
  bool _rideConfirmed = false;
  String _otp = '4821';
  Timer? _debounce;

  static const List<Map<String, dynamic>> _quickChennaiSpots = [
    {'description': 'Marina Beach, Triplicane, Chennai', 'lat': 13.0500, 'lng': 80.2824},
    {'description': 'Anna Nagar Tower Park, Chennai', 'lat': 13.0850, 'lng': 80.2101},
    {'description': 'T. Nagar Pondy Bazaar, Chennai', 'lat': 13.0418, 'lng': 80.2341},
    {'description': 'Adyar Signal, Chennai', 'lat': 13.0067, 'lng': 80.2572},
    {'description': 'Besant Nagar, Chennai', 'lat': 12.9989, 'lng': 80.2718},
    {'description': 'Chennai Central Railway Station', 'lat': 13.0827, 'lng': 80.2707},
    {'description': 'Velachery Phoenix Marketcity, Chennai', 'lat': 12.9916, 'lng': 80.2165},
    {'description': 'Guindy Kathipara, Chennai', 'lat': 13.0078, 'lng': 80.2030},
  ];

  @override
  void initState() {
    super.initState();
    _selectedVehicle = widget.initialVehicle;
    _pickupCoord = widget.initialPickupCoord;
    _destCoord = widget.initialDestinationCoord;

    if (widget.initialPickupLabel != null && widget.initialPickupLabel!.isNotEmpty) {
      _pickupCtrl.text = widget.initialPickupLabel!;
    }
    if (widget.initialDestinationLabel != null && widget.initialDestinationLabel!.isNotEmpty) {
      _destCtrl.text = widget.initialDestinationLabel!;
    }

    _pickupFocus.addListener(() {
      if (_pickupFocus.hasFocus) {
        setState(() => _activeField = 'pickup');
      }
    });
    _destFocus.addListener(() {
      if (_destFocus.hasFocus) {
        setState(() => _activeField = 'dest');
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _pickupCtrl.dispose();
    _destCtrl.dispose();
    _pickupFocus.dispose();
    _destFocus.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text, String field) {
    _activeField = field;
    if (field == 'pickup') {
      _pickupCoord = null;
    } else {
      _destCoord = null;
    }

    _debounce?.cancel();
    final q = text.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }

    // Instant local matches first
    final local = _quickChennaiSpots
        .where((s) => (s['description'] as String).toLowerCase().contains(q))
        .map((s) => {
              'description': s['description'],
              'place_id': 'geo_${s['lat']},${s['lng']}',
              'lat': s['lat'],
              'lng': s['lng'],
            })
        .toList();

    setState(() => _suggestions = local);

    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final remote = await _locationSvc.getSuggestions(text);
      if (mounted && remote.isNotEmpty) {
        setState(() => _suggestions = remote);
      }
    });
  }

  Future<void> _useCurrentGpsForPickup() async {
    setState(() {
      _locatingPickup = true;
      _pickupCtrl.text = 'Detecting current location...';
    });

    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('Location services are disabled');

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        throw Exception('Location permission denied');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 6));

      String label = 'Current Location';
      try {
        final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude)
            .timeout(const Duration(seconds: 3));
        if (marks.isNotEmpty) {
          final p = marks.first;
          final parts = [p.subLocality, p.locality]
              .where((e) => e != null && e.trim().isNotEmpty)
              .toList();
          if (parts.isNotEmpty) label = parts.join(', ');
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _pickupCoord = UserCoord(lat: pos.latitude, lng: pos.longitude);
          _pickupCtrl.text = label;
          _suggestions = [];
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _pickupCoord = UserCoord(lat: 13.0827, lng: 80.2707);
          _pickupCtrl.text = 'Chennai Central (Default)';
          _suggestions = [];
        });
      }
    } finally {
      if (mounted) {
        setState(() => _locatingPickup = false);
      }
    }
  }

  Future<void> _selectSuggestion(Map<String, dynamic> item) async {
    final desc = (item['description'] ?? '').toString();
    final placeId = (item['place_id'] ?? '').toString();
    final double? lat = item['lat'];
    final double? lng = item['lng'];

    UserCoord? coord;
    if (lat != null && lng != null) {
      coord = UserCoord(lat: lat, lng: lng);
    } else {
      coord = await _locationSvc.getPlacePosition(placeId);
    }

    coord ??= UserCoord(lat: 13.0604, lng: 80.2496);

    if (!mounted) return;
    setState(() {
      if (_activeField == 'pickup') {
        _pickupCtrl.text = desc;
        _pickupCoord = coord;
        _pickupFocus.unfocus();
      } else {
        _destCtrl.text = desc;
        _destCoord = coord;
        _destFocus.unfocus();
      }
      _suggestions = [];
    });
  }

  double get _distanceKm {
    final p = _pickupCoord;
    final d = _destCoord;
    if (p == null || d == null) return 6.2;
    final meters = Geolocator.distanceBetween(p.lat, p.lng, d.lat, d.lng);
    final km = meters / 1000.0;
    return km < 0.8 ? 0.8 : km;
  }

  int _fareFor(String vehicle) {
    final km = _distanceKm;
    switch (vehicle) {
      case 'Bike':
        return (22 + km * 9).round();
      case 'Auto':
        return (35 + km * 15).round();
      case 'Car':
      default:
        return (55 + km * 21).round();
    }
  }

  int _etaFor(String vehicle) {
    switch (vehicle) {
      case 'Bike':
        return 3;
      case 'Auto':
        return 4;
      case 'Car':
      default:
        return 6;
    }
  }

  Future<void> _confirmNormalRide() async {
    if (_pickupCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your pickup location')),
      );
      return;
    }
    if (_destCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your destination')),
      );
      return;
    }

    setState(() => _isBooking = true);

    // Resolve coordinates if typed manually without selecting a suggestion
    _pickupCoord ??= await _resolveManualAddress(_pickupCtrl.text.trim()) ??
        UserCoord(lat: 13.0827, lng: 80.2707);
    _destCoord ??= await _resolveManualAddress(_destCtrl.text.trim()) ??
        UserCoord(lat: 13.0500, lng: 80.2824);

    await Future.delayed(const Duration(milliseconds: 650));

    if (!mounted) return;
    setState(() {
      _isBooking = false;
      _otp = (1000 + Random().nextInt(9000)).toString();
      _rideConfirmed = true;
    });
  }

  Future<UserCoord?> _resolveManualAddress(String text) async {
    try {
      final results = await _locationSvc.getSuggestions(text);
      if (results.isNotEmpty) {
        return await _locationSvc.getPlacePosition(results.first['place_id']);
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: _kBorderGrey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: _rideConfirmed ? _buildConfirmedView() : _buildBookingForm(),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingForm() {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Book a Ride',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: _kTextDark,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Standard TeenCabs ride across Chennai',
                    style: TextStyle(fontSize: 13, color: _kTextGrey),
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: _kTextDark),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Pickup & Destination Inputs Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _kOffWhite,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _kBorderGrey),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _kGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: _kLightGreen, width: 2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _pickupCtrl,
                        focusNode: _pickupFocus,
                        onChanged: (v) => _onSearchChanged(v, 'pickup'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _kTextDark,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Enter pickup location',
                          hintStyle: TextStyle(color: _kTextGrey, fontWeight: FontWeight.w500),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _locatingPickup ? null : _useCurrentGpsForPickup,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        backgroundColor: _kLightGreen,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      icon: _locatingPickup
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 2, color: _kGreen),
                            )
                          : const Icon(Icons.my_location_rounded, size: 15, color: _kGreen),
                      label: const Text(
                        'GPS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _kGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, color: _kBorderGrey),
                ),
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _kGold,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _destCtrl,
                        focusNode: _destFocus,
                        onChanged: (v) => _onSearchChanged(v, 'dest'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _kTextDark,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Where to?',
                          hintStyle: TextStyle(color: _kTextGrey, fontWeight: FontWeight.w500),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_destCtrl.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18, color: _kTextGrey),
                        onPressed: () {
                          setState(() {
                            _destCtrl.clear();
                            _destCoord = null;
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Autocomplete suggestions
          if (_suggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              constraints: const BoxConstraints(maxHeight: 190),
              decoration: BoxDecoration(
                color: _kWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _kBorderGrey),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _suggestions.length,
                separatorBuilder: (_, _) => const Divider(height: 1, color: _kLightGrey),
                itemBuilder: (context, index) {
                  final item = _suggestions[index];
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.location_on_outlined, color: _kGreen, size: 20),
                    title: Text(
                      item['description'] ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    onTap: () => _selectSuggestion(item),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Choose Vehicle',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _kTextDark,
                ),
              ),
              if (_pickupCoord != null && _destCoord != null)
                Text(
                  '${_distanceKm.toStringAsFixed(1)} km trip',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _kGreen,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          for (final vehicle in ['Car', 'Auto', 'Bike']) _buildVehicleOption(vehicle),

          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isBooking ? null : _confirmNormalRide,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: _kWhite,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _isBooking
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: _kWhite, strokeWidth: 2.5),
                    )
                  : Text(
                      'Confirm $_selectedVehicle  •  Rs. ${_fareFor(_selectedVehicle)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleOption(String vehicle) {
    final isSelected = _selectedVehicle == vehicle;
    final subtitle = vehicle == 'Car'
        ? 'AC Sedan • 4 seats'
        : vehicle == 'Auto'
            ? 'Quick city auto • 3 seats'
            : 'Fast solo ride • 1 seat';

    return GestureDetector(
      onTap: () => setState(() => _selectedVehicle = vehicle),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? _kLightGreen.withValues(alpha: 0.65) : _kWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _kGreen : _kBorderGrey,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            VehicleIllustration(vehicleType: vehicle, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        vehicle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _kTextDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_etaFor(vehicle)} min away',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _kGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: _kTextGrey),
                  ),
                ],
              ),
            ),
            Text(
              'Rs. ${_fareFor(vehicle)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _kTextDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmedView() {
    final driverName = _selectedVehicle == 'Bike'
        ? 'Karthik S.'
        : _selectedVehicle == 'Auto'
            ? 'Murugan R.'
            : 'Aravind K.';
    final plate = _selectedVehicle == 'Bike'
        ? 'TN 09 CK 4120'
        : _selectedVehicle == 'Auto'
            ? 'TN 01 AV 8834'
            : 'TN 07 DE 2905';

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _kLightGreen,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified_rounded, size: 16, color: _kGreen),
                const SizedBox(width: 6),
                Text(
                  '$_selectedVehicle Confirmed • Arriving in ${_etaFor(_selectedVehicle)} mins',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _kGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Your ride is on the way',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: _kTextDark,
            ),
          ),
          const SizedBox(height: 18),

          // Driver & OTP Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _kDarkGreen,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: _kWhite.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: VehicleIllustration(vehicleType: _selectedVehicle, size: 44),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driverName,
                        style: const TextStyle(
                          color: _kWhite,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        plate,
                        style: const TextStyle(
                          color: Color(0xFFE1B878),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _kGold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'PIN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _kDarkGreen,
                        ),
                      ),
                      Text(
                        _otp,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: _kDarkGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Route Summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _kOffWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _kBorderGrey),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.circle, size: 10, color: _kGreen),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _pickupCtrl.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.square, size: 10, color: _kGold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _destCtrl.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kTextDark,
                    side: const BorderSide(color: _kBorderGrey),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    setState(() => _rideConfirmed = false);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreen,
                    foregroundColor: _kWhite,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Change Ride', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
