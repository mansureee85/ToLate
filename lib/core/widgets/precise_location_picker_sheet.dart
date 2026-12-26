import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../app/app_colors.dart';
import '../../data/repositories/location_repository.dart';
import '../../paribarik_khoroch/features/smart_location/services/smart_location_service.dart';
import '../localization/app_localizations.dart';
import '../services/ai_config_service.dart';
import '../services/location_auto_fill_service.dart';

/// Universal High-Precision 3-Tier Indoor GPS + Interactive Map Pin Picker
/// for ALL ToLate users (Tenant Residence, Landlord Building, Flat/House/Land/Mess Listing).
/// Auto-resolves Bangladesh Division, District, Upazila/Thana, Area & Google Maps URL.
class PreciseLocationPickerSheet extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  final String title;

  const PreciseLocationPickerSheet({
    super.key,
    this.initialLat,
    this.initialLng,
    this.title = 'প্রিসাইজ লোকেশন পিন করুন',
  });

  static Future<ResolvedBangladeshAddress?> pick(
    BuildContext context, {
    double? initialLat,
    double? initialLng,
    String title = 'প্রিসাইজ লোকেশন পিন করুন',
  }) {
    return showModalBottomSheet<ResolvedBangladeshAddress>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PreciseLocationPickerSheet(
        initialLat: initialLat,
        initialLng: initialLng,
        title: title,
      ),
    );
  }

  @override
  State<PreciseLocationPickerSheet> createState() =>
      _PreciseLocationPickerSheetState();
}

class _PreciseLocationPickerSheetState
    extends State<PreciseLocationPickerSheet> {
  final MapController _mapController = MapController();
  LatLng _pin = const LatLng(23.8103, 90.4125); // Default Dhaka center
  double? _accuracyMeters;
  bool _locating = false;
  bool _resolving = false;
  ResolvedBangladeshAddress? _resolved;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    if (widget.initialLat != null && widget.initialLng != null) {
      _pin = LatLng(widget.initialLat!, widget.initialLng!);
      WidgetsBinding.instance.addPostFrameCallback((_) => _resolvePin(_pin));
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fetchPreciseGps());
    }
  }

  Future<void> _fetchPreciseGps() async {
    setState(() {
      _locating = true;
      _statusMsg = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) {
          setState(() => _statusMsg = 'ফোনের GPS বন্ধ আছে — লোকেশন সেটিংস ওপেন হচ্ছে...');
        }
        await Geolocator.openLocationSettings();
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return;
      }

      // 1. Try Paribarik Khoroch's 3-tier native high-accuracy indoor GPS first
      final nativeLoc =
          await SmartLocationService.instance.getCurrentHighAccuracyLocation();
      double? lat;
      double? lng;
      double? acc;

      if (nativeLoc != null &&
          nativeLoc.errorCode == null &&
          (nativeLoc.latitude != 0 || nativeLoc.longitude != 0)) {
        lat = nativeLoc.latitude;
        lng = nativeLoc.longitude;
        acc = nativeLoc.accuracyMeters;
      } else {
        // 2. Fallback to Geolocator high accuracy
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 12),
          ),
        );
        lat = pos.latitude;
        lng = pos.longitude;
        acc = pos.accuracy;
      }

      if (!mounted) return;
      final newPin = LatLng(lat, lng);
      setState(() {
        _pin = newPin;
        _accuracyMeters = acc;
      });
      try {
        _mapController.move(newPin, 17.0);
      } catch (_) {}
      await _resolvePin(newPin);
    } catch (_) {
      if (mounted) {
        setState(() => _statusMsg = 'GPS সিগন্যাল দুর্বল—ম্যাপে ট্যাপ করে সরাসরি আপনার জায়গা পিন করুন।');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _resolvePin(LatLng point) async {
    setState(() => _resolving = true);
    try {
      final locRepo = context.read<LocationRepository>();
      final aiConfig = context.read<AiConfigService>();
      final address = await LocationAutoFillService.resolveCoordinates(
        point.latitude,
        point.longitude,
        locRepo,
        aiConfig: aiConfig,
      );
      if (mounted) {
        setState(() => _resolved = address);
      }
    } catch (_) {
      // Even if offline reverse-geocoding fails, keep exact coordinates + Google Maps URL
      if (mounted) {
        setState(() {
          _resolved = ResolvedBangladeshAddress(
            latitude: point.latitude,
            longitude: point.longitude,
            area: '',
            detailedAddress: '',
            googleMapsUrl:
                'https://www.google.com/maps/search/?api=1&query=${point.latitude},${point.longitude}',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetHeight = MediaQuery.of(context).size.height * 0.86;
    final addrSummary = _resolved == null
        ? context.tr('ম্যাপে আপনার বাসা/জমির ওপর ট্যাপ করুন...', 'Tap on your house or land on the map...')
        : [
            _resolved!.area,
            _resolved!.upazilaNameBn ?? '',
            _resolved!.districtNameBn ?? '',
            _resolved!.divisionNameBn ?? '',
          ].where((s) => s.trim().isNotEmpty).join(', ');

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 8),
            child: Row(
              children: [
                const Icon(Icons.my_location_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        _accuracyMeters != null
                            ? 'GPS নির্ভুলতা: ±${_accuracyMeters!.round()} মিটার • ম্যাপে ট্যাপ করে সূক্ষ্মভাবে পিন করুন'
                            : 'ম্যাপে ট্যাপ করে সঠিক বাড়ি/ফ্ল্যাট/জমির অবস্থান পিন করুন',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _pin,
                    initialZoom: 16.5,
                    onTap: (_, tapped) {
                      setState(() {
                        _pin = tapped;
                        _accuracyMeters = null;
                      });
                      _resolvePin(tapped);
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.tolate.marketplace.tolate',
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _pin,
                          radius: (_accuracyMeters ?? 25).clamp(15, 80),
                          useRadiusInMeter: true,
                          color: AppColors.primary.withValues(alpha: 0.16),
                          borderColor: AppColors.primary,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _pin,
                          width: 46,
                          height: 46,
                          alignment: Alignment.topCenter,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.red,
                            size: 44,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: FloatingActionButton.small(
                    heroTag: 'precise_gps_locate_btn',
                    backgroundColor: context.cardBg,
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    onPressed: _locating ? null : _fetchPreciseGps,
                    child: _locating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_statusMsg != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        _statusMsg!,
                        style: const TextStyle(fontSize: 12, color: AppColors.accent, fontWeight: FontWeight.w600),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        if (_resolving)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          const Icon(Icons.place_rounded, size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _resolving
                                ? 'ঠিকানা শনাক্ত করা হচ্ছে...'
                                : (addrSummary.isNotEmpty
                                    ? addrSummary
                                    : '${_pin.latitude.toStringAsFixed(5)}, ${_pin.longitude.toStringAsFixed(5)}'),
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                      label: Text(
                        context.tr('এই প্রিসাইজ লোকেশন নিশ্চিত করুন', 'Confirm Precise Location'),
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                      ),
                      onPressed: _resolving
                          ? null
                          : () {
                              final result = _resolved ??
                                  ResolvedBangladeshAddress(
                                    latitude: _pin.latitude,
                                    longitude: _pin.longitude,
                                    area: '',
                                    detailedAddress: '',
                                    googleMapsUrl:
                                        'https://www.google.com/maps/search/?api=1&query=${_pin.latitude},${_pin.longitude}',
                                  );
                              Navigator.pop(context, result);
                            },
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

