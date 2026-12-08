import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../services/location_service.dart';
import '../../services/session_data.dart';
import '../onboarding/pre_swipe_screen.dart';
import 'chennai_places_data.dart';
import 'ride_options_map_screen.dart';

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

class BookRideLocationScreen extends StatefulWidget {
  final String initialVehicle;
  final String initialPickupLabel;
  final UserCoord initialPickupCoord;
  final String? initialDestinationLabel;
  final UserCoord? initialDestinationCoord;

  const BookRideLocationScreen({
    super.key,
    this.initialVehicle = 'Auto',
    required this.initialPickupLabel,
    required this.initialPickupCoord,
    this.initialDestinationLabel,
    this.initialDestinationCoord,
  });

  @override
  State<BookRideLocationScreen> createState() => _BookRideLocationScreenState();
}

class _BookRideLocationScreenState extends State<BookRideLocationScreen> {
  final LocationService _locationSvc = LocationService();
  final PlacesMemoryStore _placesStore = PlacesMemoryStore();

  final TextEditingController _pickupCtrl = TextEditingController();
  final TextEditingController _destCtrl = TextEditingController();
  final FocusNode _pickupFocus = FocusNode();
  final FocusNode _destFocus = FocusNode();

  late UserCoord _pickupCoord;
  UserCoord? _destCoord;
  String _activeField = 'dest';
  List<Map<String, dynamic>> _suggestions = [];
  bool _locatingPickup = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _pickupCoord = widget.initialPickupCoord;
    _pickupCtrl.text = widget.initialPickupLabel;
    _destCoord = widget.initialDestinationCoord;
    if (widget.initialDestinationLabel != null) {
      _destCtrl.text = widget.initialDestinationLabel!;
    }

    _placesStore.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });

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

    // Focus destination automatically if empty
    if (_destCtrl.text.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _destFocus.requestFocus();
      });
    }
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

  void _onQueryChanged(String input, String field) {
    _activeField = field;
    if (field == 'dest') _destCoord = null;

    _debounce?.cancel();
    if (input.trim().isEmpty) {
      setState(() => _suggestions = []);
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final results = await _locationSvc.getSuggestions(input);
      if (mounted) {
        setState(() => _suggestions = results);
      }
    });
  }

  Future<void> _refreshCurrentLocation() async {
    setState(() => _locatingPickup = true);
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 6));
      String label = '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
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
    } finally {
      if (mounted) setState(() => _locatingPickup = false);
    }
  }

  void _openMapSelection({required bool forPickup}) {
    final startCoord = forPickup
        ? _pickupCoord
        : (_destCoord ?? _pickupCoord);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MapSelectionPage(
          initialLocation: startCoord,
          isPickup: forPickup,
          onLocationSelected: (coord, address) {
            setState(() {
              if (forPickup) {
                _pickupCoord = coord;
                _pickupCtrl.text = address;
              } else {
                _destCoord = coord;
                _destCtrl.text = address;
              }
              _suggestions = [];
            });
            if (!forPickup) {
              _proceedToRideOptions(address, coord);
            }
          },
        ),
      ),
    );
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
        _pickupCoord = coord!;
        _suggestions = [];
        _destFocus.requestFocus();
      } else {
        _destCtrl.text = desc;
        _destCoord = coord;
        _suggestions = [];
      }
    });

    if (_activeField == 'dest' && _destCoord != null) {
      _proceedToRideOptions(desc, _destCoord!);
    }
  }

  void _selectPlaceEntry(PlaceEntry entry) {
    setState(() {
      _destCtrl.text = entry.label;
      _destCoord = entry.coord;
      _suggestions = [];
    });
    _proceedToRideOptions('${entry.label}, ${entry.address}', entry.coord);
  }

  void _proceedToRideOptions(String destLabel, UserCoord destCoord) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RideOptionsMapScreen(
          initialVehicle: widget.initialVehicle,
          pickupLabel: _pickupCtrl.text.trim().isEmpty ? 'Current Location' : _pickupCtrl.text.trim(),
          pickupCoord: _pickupCoord,
          destLabel: destLabel,
          destCoord: destCoord,
        ),
      ),
    );
  }

  void _openSavedPlacesManager() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SavedPlacesSheet(
        placesStore: _placesStore,
        currentLat: _pickupCoord.lat,
        currentLng: _pickupCoord.lng,
        onPlacePicked: (entry) {
          Navigator.pop(ctx);
          _selectPlaceEntry(entry);
        },
        onChanged: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 10),
            _buildLocationBox(),
            const SizedBox(height: 12),
            _buildSavedPlacesBar(),
            const Divider(height: 1, color: _kBorderGrey),
            Expanded(
              child: _suggestions.isNotEmpty
                  ? _buildSuggestionsList()
                  : _buildRecentsAndMapList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: _kTextDark, size: 24),
          ),
          const SizedBox(width: 4),
          const Text(
            'Book a ride',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: _kTextDark,
            ),
          ),
          const Spacer(),
          if (_destCoord != null)
            TextButton(
              onPressed: () => _proceedToRideOptions(_destCtrl.text.trim(), _destCoord!),
              style: TextButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: _kWhite,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: const Text('Next', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _buildLocationBox() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: _kWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kGreen, width: 1.8),
          boxShadow: [
            BoxShadow(
              color: _kDarkGreen.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Column(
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
                Container(width: 1.6, height: 32, color: _kBorderGrey),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _kGold,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _pickupCtrl,
                          focusNode: _pickupFocus,
                          onChanged: (v) => _onQueryChanged(v, 'pickup'),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: _kTextDark,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Pickup location',
                            hintStyle: TextStyle(color: _kTextGrey, fontWeight: FontWeight.w500),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _locatingPickup ? null : _refreshCurrentLocation,
                        child: _locatingPickup
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: _kGreen),
                              )
                            : const Icon(Icons.my_location_rounded, size: 18, color: _kGreen),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(height: 1, color: _kBorderGrey),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _destCtrl,
                          focusNode: _destFocus,
                          onChanged: (v) => _onQueryChanged(v, 'dest'),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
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
                        GestureDetector(
                          onTap: () => setState(() {
                            _destCtrl.clear();
                            _destCoord = null;
                            _suggestions = [];
                          }),
                          child: const Icon(Icons.close_rounded, size: 18, color: _kTextGrey),
                        ),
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

  Widget _buildSavedPlacesBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: _openSavedPlacesManager,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _kOffWhite,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _kBorderGrey),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, size: 17, color: _kGold),
                  SizedBox(width: 6),
                  Text(
                    'Saved places',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _kTextDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _openMapSelection(forPickup: _activeField == 'pickup'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _kLightGreen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on_rounded, size: 16, color: _kGreen),
                  SizedBox(width: 5),
                  Text(
                    'Pick on map',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _kGreen,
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

  Widget _buildSuggestionsList() {
    return ListView.separated(
      itemCount: _suggestions.length,
      separatorBuilder: (_, _) => const Divider(height: 1, color: _kLightGrey),
      itemBuilder: (context, index) {
        final item = _suggestions[index];
        return ListTile(
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _kLightGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.location_on_outlined, color: _kGreen, size: 20),
          ),
          title: Text(
            (item['description'] ?? '').toString(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kTextDark),
          ),
          onTap: () => _selectSuggestion(item),
        );
      },
    );
  }

  Widget _buildRecentsAndMapList() {
    final saved = _placesStore.savedPlaces;
    final recents = _placesStore.recentPlaces;

    return ListView(
      children: [
        if (saved.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Text(
              'SAVED PLACES',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: _kTextGrey,
              ),
            ),
          ),
          for (final entry in saved) _buildPlaceTile(entry, isSaved: true),
        ],
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18, 6),
          child: Text(
            'RECENTLY BOOKED PLACES',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: _kTextGrey,
            ),
          ),
        ),
        for (final entry in recents) _buildPlaceTile(entry, isSaved: false),
        const Divider(height: 1, color: _kLightGrey),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          leading: Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: _kLightGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add_location_alt_rounded, color: _kGreen, size: 20),
          ),
          title: const Text(
            'Set location on map',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kTextDark),
          ),
          subtitle: const Text(
            'Pin exact pickup or drop point',
            style: TextStyle(fontSize: 12, color: _kTextGrey),
          ),
          trailing: const Icon(Icons.chevron_right_rounded, color: _kTextGrey),
          onTap: () => _openMapSelection(forPickup: _activeField == 'pickup'),
        ),
      ],
    );
  }

  Widget _buildPlaceTile(PlaceEntry entry, {required bool isSaved}) {
    final dist = entry.distanceFrom(_pickupCoord.lat, _pickupCoord.lng);
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          leading: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSaved ? Icons.star_rounded : Icons.history_rounded,
                color: isSaved ? _kGold : _kGreen,
                size: 20,
              ),
              const SizedBox(height: 2),
              Text(
                dist,
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _kTextGrey),
              ),
            ],
          ),
          title: Text(
            entry.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kTextDark),
          ),
          subtitle: Text(
            entry.address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: _kTextGrey),
          ),
          onTap: () => _selectPlaceEntry(entry),
        ),
        const Divider(height: 1, indent: 70, color: _kLightGrey),
      ],
    );
  }
}

// ── SAVED PLACES MANAGER SHEET ──────────────────────────────────

class _SavedPlacesSheet extends StatefulWidget {
  final PlacesMemoryStore placesStore;
  final double currentLat;
  final double currentLng;
  final ValueChanged<PlaceEntry> onPlacePicked;
  final VoidCallback onChanged;

  const _SavedPlacesSheet({
    required this.placesStore,
    required this.currentLat,
    required this.currentLng,
    required this.onPlacePicked,
    required this.onChanged,
  });

  @override
  State<_SavedPlacesSheet> createState() => _SavedPlacesSheetState();
}

class _SavedPlacesSheetState extends State<_SavedPlacesSheet> {
  final TextEditingController _labelCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final LocationService _locationSvc = LocationService();
  List<Map<String, dynamic>> _searchResults = [];
  bool _adding = false;

  @override
  void dispose() {
    _labelCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  void _searchAddress(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    final res = await _locationSvc.getSuggestions(q);
    if (mounted) setState(() => _searchResults = res);
  }

  Future<void> _saveFromSuggestion(Map<String, dynamic> item) async {
    final desc = (item['description'] ?? '').toString();
    final placeId = (item['place_id'] ?? '').toString();
    final coord = await _locationSvc.getPlacePosition(placeId) ??
        UserCoord(lat: widget.currentLat, lng: widget.currentLng);
    final label = _labelCtrl.text.trim().isNotEmpty
        ? _labelCtrl.text.trim()
        : desc.split(',').first.trim();

    await widget.placesStore.addSavedPlace(
      PlaceEntry(
        label: label,
        address: desc,
        lat: coord.lat,
        lng: coord.lng,
        isSaved: true,
      ),
    );
    widget.onChanged();
    if (mounted) {
      setState(() {
        _adding = false;
        _labelCtrl.clear();
        _addressCtrl.clear();
        _searchResults = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.placesStore.savedPlaces;
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: _kBorderGrey, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Saved places',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _kTextDark),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _adding = !_adding),
                icon: Icon(_adding ? Icons.close_rounded : Icons.add_rounded, color: _kGreen),
                label: Text(
                  _adding ? 'Cancel' : 'Add place',
                  style: const TextStyle(color: _kGreen, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (_adding) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _labelCtrl,
              decoration: InputDecoration(
                hintText: 'Label (e.g., Home, College, Tuition)',
                filled: true,
                fillColor: _kOffWhite,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _addressCtrl,
              onChanged: _searchAddress,
              decoration: InputDecoration(
                hintText: 'Search Chennai address...',
                prefixIcon: const Icon(Icons.search_rounded, color: _kGreen),
                filled: true,
                fillColor: _kOffWhite,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: _searchResults.length,
                itemBuilder: (_, i) {
                  final item = _searchResults[i];
                  return ListTile(
                    leading: const Icon(Icons.add_location_alt_outlined, color: _kGreen),
                    title: Text(
                      (item['description'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    onTap: () => _saveFromSuggestion(item),
                  );
                },
              ),
            ),
          ] else
            Expanded(
              child: saved.isEmpty
                  ? const Center(
                      child: Text(
                        'No saved places yet. Tap Add place above.',
                        style: TextStyle(color: _kTextGrey),
                      ),
                    )
                  : ListView.separated(
                      itemCount: saved.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, color: _kLightGrey),
                      itemBuilder: (_, i) {
                        final entry = saved[i];
                        return ListTile(
                          leading: const Icon(Icons.star_rounded, color: _kGold),
                          title: Text(entry.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(entry.address, maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: _kTextGrey, size: 20),
                            onPressed: () async {
                              await widget.placesStore.removeSavedPlace(entry.label);
                              widget.onChanged();
                              if (mounted) setState(() {});
                            },
                          ),
                          onTap: () => widget.onPlacePicked(entry),
                        );
                      },
                    ),
            ),
        ],
      ),
    );
  }
}
