import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/session_data.dart';
import 'chennai_places_data.dart';
import 'home_illustrations.dart';

const Color _kGreen = Color(0xFF024425);
const Color _kDarkGreen = Color(0xFF003019);
const Color _kGold = Color(0xFFD4A843);
const Color _kAccentGold = Color(0xFFE1B878);
const Color _kWhite = Color(0xFFFFFFFF);
const Color _kOffWhite = Color(0xFFF7F9F7);
const Color _kBorderGrey = Color(0xFFE2E6E2);
const Color _kTextGrey = Color(0xFF6E7870);
const Color _kTextDark = Color(0xFF142018);
const Color _kLightGreen = Color(0xFFE8F5E9);

class RideOptionsMapScreen extends StatefulWidget {
  final String initialVehicle;
  final String pickupLabel;
  final UserCoord pickupCoord;
  final String destLabel;
  final UserCoord destCoord;

  const RideOptionsMapScreen({
    super.key,
    this.initialVehicle = 'Auto',
    required this.pickupLabel,
    required this.pickupCoord,
    required this.destLabel,
    required this.destCoord,
  });

  @override
  State<RideOptionsMapScreen> createState() => _RideOptionsMapScreenState();
}

class _RideOptionsMapScreenState extends State<RideOptionsMapScreen> {
  late String _selectedVehicle;
  String _paymentMode = 'Cash'; // 'Cash' or 'Pay Online'
  bool _rideConfirmed = false;
  String _otp = '4821';

  GoogleMapController? _mapController;
  late final Set<Marker> _markers;
  late final Set<Polyline> _polylines;
  final int _nearbyRidesCount = 8;

  @override
  void initState() {
    super.initState();
    _selectedVehicle = widget.initialVehicle;
    _setupMapOverlays();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  void _setupMapOverlays() {
    final p = LatLng(widget.pickupCoord.lat, widget.pickupCoord.lng);
    final d = LatLng(widget.destCoord.lat, widget.destCoord.lng);

    // Generate 8 nearby ride markers around the pickup location
    final nearbyOffsets = [
      const [0.0025, 0.0018, 'Auto'],
      const [-0.0020, 0.0028, 'Auto'],
      const [0.0032, -0.0019, 'Auto'],
      const [-0.0015, -0.0026, 'Car'],
      const [0.0014, 0.0034, 'Car'],
      const [-0.0034, 0.0011, 'Bike'],
      const [0.0022, -0.0030, 'Bike'],
      const [-0.0028, -0.0012, 'Bike'],
    ];

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('pickup'),
        position: p,
        infoWindow: InfoWindow(title: 'Pickup: ${widget.pickupLabel}'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ),
      Marker(
        markerId: const MarkerId('dest'),
        position: d,
        infoWindow: InfoWindow(title: 'Drop: ${widget.destLabel}'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      ),
    };

    for (int i = 0; i < nearbyOffsets.length; i++) {
      final off = nearbyOffsets[i];
      final vType = off[2] as String;
      final hue = vType == 'Auto'
          ? BitmapDescriptor.hueYellow
          : vType == 'Car'
              ? BitmapDescriptor.hueAzure
              : BitmapDescriptor.hueViolet;
      markers.add(
        Marker(
          markerId: MarkerId('nearby_$i'),
          position: LatLng(
            p.latitude + (off[0] as double),
            p.longitude + (off[1] as double),
          ),
          infoWindow: InfoWindow(title: 'Nearby $vType'),
          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
        ),
      );
    }

    _markers = markers;
    _polylines = {
      Polyline(
        polylineId: const PolylineId('route'),
        points: [p, d],
        color: _kGreen,
        width: 5,
      ),
    };
  }

  void _fitBounds() {
    if (_mapController == null) return;
    final swLat = min(widget.pickupCoord.lat, widget.destCoord.lat);
    final swLng = min(widget.pickupCoord.lng, widget.destCoord.lng);
    final neLat = max(widget.pickupCoord.lat, widget.destCoord.lat);
    final neLng = max(widget.pickupCoord.lng, widget.destCoord.lng);

    if ((neLat - swLat).abs() < 0.001 && (neLng - swLng).abs() < 0.001) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(widget.pickupCoord.lat, widget.pickupCoord.lng),
          14.5,
        ),
      );
      return;
    }

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(swLat, swLng),
          northeast: LatLng(neLat, neLng),
        ),
        70,
      ),
    );
  }

  double get _distanceKm {
    final meters = Geolocator.distanceBetween(
      widget.pickupCoord.lat,
      widget.pickupCoord.lng,
      widget.destCoord.lat,
      widget.destCoord.lng,
    );
    final km = meters / 1000.0;
    return km < 0.8 ? 0.8 : km;
  }

  double _fareFor(String vehicle) {
    final km = _distanceKm;
    switch (vehicle) {
      case 'Bike':
        return (22 + km * 8.5);
      case 'Auto':
        return (38 + km * 15.2);
      case 'Car':
      default:
        return (60 + km * 21.5);
    }
  }

  int _etaMinsFor(String vehicle) {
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

  String _arrivalTimeStr(String vehicle) {
    final tripMins = max(6, (_distanceKm / 25 * 60).round()) + _etaMinsFor(vehicle);
    final arrival = DateTime.now().add(Duration(minutes: tripMins));
    final hour12 = arrival.hour % 12 == 0 ? 12 : arrival.hour % 12;
    final minStr = arrival.minute.toString().padLeft(2, '0');
    final period = arrival.hour >= 12 ? 'pm' : 'am';
    return '$hour12:$minStr $period';
  }

  void _openPaymentSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: _kWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: _kBorderGrey, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const Text(
              'Payment method',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: _kTextDark),
            ),
            const SizedBox(height: 14),
            _paymentOptionTile(
              title: 'Cash',
              subtitle: 'Pay directly to your driver after the ride',
              icon: Icons.payments_rounded,
              selected: _paymentMode == 'Cash',
              onTap: () {
                setState(() => _paymentMode = 'Cash');
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 10),
            _paymentOptionTile(
              title: 'Pay Online',
              subtitle: 'UPI, cards or digital wallet',
              icon: Icons.qr_code_scanner_rounded,
              selected: _paymentMode == 'Pay Online',
              onTap: () {
                setState(() => _paymentMode = 'Pay Online');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentOptionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? _kLightGreen : _kOffWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? _kGreen : _kBorderGrey, width: selected ? 1.8 : 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: _kGreen, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _kTextDark)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: _kTextGrey)),
                ],
              ),
            ),
            if (selected) const Icon(Icons.check_circle_rounded, color: _kGreen, size: 22),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRide() async {
    await PlacesMemoryStore().recordRecentBooking(
      PlaceEntry(
        label: widget.destLabel.split(',').first.trim(),
        address: widget.destLabel,
        lat: widget.destCoord.lat,
        lng: widget.destCoord.lng,
      ),
    );

    if (!mounted) return;
    setState(() {
      _otp = (1000 + Random().nextInt(9000)).toString();
      _rideConfirmed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: _kWhite,
      body: Column(
        children: [
          // Top Map Section
          SizedBox(
            height: screenH * 0.42,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: LatLng(widget.pickupCoord.lat, widget.pickupCoord.lng),
                    zoom: 13.5,
                  ),
                  markers: _markers,
                  polylines: _polylines,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  onMapCreated: (ctrl) {
                    _mapController = ctrl;
                    Future.delayed(const Duration(milliseconds: 350), _fitBounds);
                  },
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: _kWhite,
                          radius: 21,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_rounded, color: _kTextDark, size: 20),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: _kWhite,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.10),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.pickupLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _kGreen),
                                ),
                                Text(
                                  widget.destLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: _kTextDark),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Nearby rides badge on map
                Positioned(
                  bottom: 12,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: _kDarkGreen,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_car_filled_rounded, size: 14, color: _kAccentGold),
                        const SizedBox(width: 6),
                        Text(
                          '$_nearbyRidesCount rides nearby  •  ${_distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(
                            color: _kWhite,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Sheet Section
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: _kWhite,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: _kDarkGreen.withValues(alpha: 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: _rideConfirmed ? _buildConfirmedPanel() : _buildVehicleSelectionPanel(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleSelectionPanel() {
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(color: _kBorderGrey, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _buildVehicleRow(vehicle: 'Auto', seats: 3),
              _buildVehicleRow(vehicle: 'Car', seats: 4),
              _buildVehicleRow(vehicle: 'Bike', seats: 1),
            ],
          ),
        ),
        // Bottom Payment + Choose CTA
        Container(
          padding: EdgeInsets.fromLTRB(16, 10, 16, MediaQuery.of(context).padding.bottom + 14),
          decoration: const BoxDecoration(
            color: _kWhite,
            border: Border(top: BorderSide(color: _kBorderGrey)),
          ),
          child: Column(
            children: [
              InkWell(
                onTap: _openPaymentSelector,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _kLightGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _paymentMode == 'Cash' ? Icons.payments_rounded : Icons.qr_code_scanner_rounded,
                          size: 18,
                          color: _kGreen,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _paymentMode,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kTextDark),
                      ),
                      const Spacer(),
                      const Icon(Icons.chevron_right_rounded, color: _kTextGrey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _confirmRide,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreen,
                    foregroundColor: _kWhite,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Choose $_selectedVehicle',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleRow({required String vehicle, required int seats}) {
    final isSelected = _selectedVehicle == vehicle;
    final fare = _fareFor(vehicle);
    final eta = _etaMinsFor(vehicle);

    return GestureDetector(
      onTap: () => setState(() => _selectedVehicle = vehicle),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? _kLightGreen.withValues(alpha: 0.45) : _kWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _kGreen : _kBorderGrey,
            width: isSelected ? 2.2 : 1,
          ),
        ),
        child: Row(
          children: [
            VehicleIllustration(vehicleType: vehicle, size: 54),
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
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _kTextDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.person_rounded, size: 14, color: _kTextDark),
                      const SizedBox(width: 2),
                      Text(
                        '$seats',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _kTextDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_arrivalTimeStr(vehicle)}  •  $eta min away',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: _kTextGrey),
                  ),
                ],
              ),
            ),
            Text(
              'Rs. ${fare.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: _kTextDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmedPanel() {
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
      padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(context).padding.bottom + 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: _kLightGreen, borderRadius: BorderRadius.circular(20)),
            child: Text(
              '$_selectedVehicle Confirmed  •  $_paymentMode',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _kGreen),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Driver is on the way',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _kTextDark),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _kDarkGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                VehicleIllustration(vehicleType: _selectedVehicle, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driverName,
                        style: const TextStyle(color: _kWhite, fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        plate,
                        style: const TextStyle(color: _kAccentGold, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: _kGold, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      const Text('PIN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _kDarkGreen)),
                      Text(_otp, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _kDarkGreen)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: _kWhite,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Back to Home', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}
