import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/location_zone_model.dart';
import '../../services/smart_location_service.dart';

/// Interactive OpenStreetMap picker with exact meter Circle preview,
/// live GPS accuracy badge, 50/75/100/150/200m presets + Custom Radius, and Dwell confirmation.
class ZoneMapPickerScreen extends StatefulWidget {
  final LocationZoneModel zone;
  const ZoneMapPickerScreen({super.key, required this.zone});

  @override
  State<ZoneMapPickerScreen> createState() => _ZoneMapPickerScreenState();
}

class _ZoneMapPickerScreenState extends State<ZoneMapPickerScreen> {
  static const _presetRadii = [50.0, 75.0, 100.0, 150.0, 200.0];
  static const _dwellOptions = [30, 60, 120, 180, 300];
  static const _intervalOptions = [30, 60, 120];

  final _mapController = MapController();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _customRadiusCtrl;

  late LatLng _pin;
  late double _radius;
  late int _dwellSeconds;
  late int _alarmInterval;
  double? _gpsAccuracy;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.zone.name);
    _radius = widget.zone.radiusMeters.clamp(30.0, 1000.0);
    _customRadiusCtrl = TextEditingController(text: _radius.round().toString());
    _dwellSeconds = widget.zone.dwellSeconds;
    _alarmInterval = widget.zone.alarmIntervalMinutes;
    _pin = widget.zone.hasLocation
        ? LatLng(widget.zone.latitude, widget.zone.longitude)
        : const LatLng(24.3745, 88.6042); // Rajshahi / Bangladesh fallback until GPS fix
    if (!widget.zone.hasLocation) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fetchGps());
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _customRadiusCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchGps() async {
    setState(() => _locating = true);
    var fix = await SmartLocationService.instance.getCurrentHighAccuracyLocation();
    if (fix?.errorCode == 'NO_PERMISSION') {
      await SmartLocationService.instance.requestLocationPermission();
      await Future.delayed(const Duration(seconds: 2));
      fix = await SmartLocationService.instance.getCurrentHighAccuracyLocation();
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (fix != null && !fix.hasError) {
        _pin = LatLng(fix.latitude, fix.longitude);
        _gpsAccuracy = fix.accuracyMeters;
        _mapController.move(_pin, 17.2);
      }
    });
    if (fix == null || fix.hasError) {
      final msg = switch (fix?.errorCode) {
        'NO_PERMISSION' => 'অ্যাপকে লোকেশন পারমিশন (Allow) দিন, তারপর আবার চাপুন।',
        'GPS_OFF' => 'ফোনের লোকেশন / GPS সুইচ অন করুন।',
        _ => 'ঘরের ভেতর GPS সিগন্যাল দুর্বল—আবার চাপুন অথবা সরাসরি ম্যাপে ট্যাপ করে পিন বসান।',
      };
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  Color get _zoneColor => switch (widget.zone.type) {
        ZoneType.quick => const Color(0xFFD84315),
        ZoneType.office => const Color(0xFF00897B),
        ZoneType.home => const Color(0xFF1E88E5),
        ZoneType.mosque => const Color(0xFF2E7D32),
      };

  void _setRadius(double r) {
    final clamped = r.clamp(30.0, 1000.0);
    setState(() {
      _radius = clamped;
      _customRadiusCtrl.text = clamped.round().toString();
    });
  }

  Future<void> _save() async {
    final parsedCustom = double.tryParse(_customRadiusCtrl.text.trim());
    final finalRadius = (parsedCustom ?? _radius).clamp(30.0, 1000.0);
    final updated = widget.zone.copyWith(
      name: _nameCtrl.text.trim().isEmpty ? widget.zone.name : _nameCtrl.text.trim(),
      latitude: _pin.latitude,
      longitude: _pin.longitude,
      radiusMeters: finalRadius,
      dwellSeconds: _dwellSeconds,
      alarmIntervalMinutes: _alarmInterval,
      isEnabled: true,
    );
    await SmartLocationService.instance.updateZone(updated);
    if (mounted) Navigator.pop(context, updated);
  }

  @override
  Widget build(BuildContext context) {
    final accColor = _gpsAccuracy == null
        ? Colors.blueGrey
        : (_gpsAccuracy! <= 15 ? Colors.green.shade700 : (_gpsAccuracy! <= 35 ? Colors.orange.shade700 : Colors.red.shade700));

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.zone.name} • লোকেশন সেটআপ', style: const TextStyle(fontSize: 15.5)),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check, color: Colors.white),
            label: const Text('সেভ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 44),
        ],
      ),
      body: Column(
        children: [
          // Interactive OpenStreetMap with Meter-Exact Geofence Circle
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _pin,
                    initialZoom: 16.8,
                    onTap: (_, latLng) => setState(() => _pin = latLng),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.paribarikkhoroch.paribarikkhoroch',
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _pin,
                          radius: _radius,
                          useRadiusInMeter: true,
                          color: _zoneColor.withOpacity(0.22),
                          borderColor: _zoneColor,
                          borderStrokeWidth: 2.5,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _pin,
                          width: 42,
                          height: 42,
                          child: Icon(Icons.location_on, color: _zoneColor, size: 40),
                        ),
                      ],
                    ),
                  ],
                ),
                // Live GPS Accuracy Chip
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 6)],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.gps_fixed, size: 15, color: accColor),
                        const SizedBox(width: 5),
                        Text(
                          _gpsAccuracy == null
                              ? 'ম্যাপে ট্যাপ করুন বা GPS নিন'
                              : 'GPS নির্ভুলতা: ±${_gpsAccuracy!.toStringAsFixed(0)} মিটার',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: accColor),
                        ),
                      ],
                    ),
                  ),
                ),
                // Current High-Accuracy GPS Button
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: FloatingActionButton.extended(
                    heroTag: 'gps_btn',
                    backgroundColor: _zoneColor,
                    foregroundColor: Colors.white,
                    onPressed: _locating ? null : _fetchGps,
                    icon: _locating
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.my_location, size: 18),
                    label: Text(_locating ? 'খুঁজছে...' : 'বর্তমান লোকেশন', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                  ),
                ),
              ],
            ),
          ),

          // Controls Panel: Name, Radius Presets + Custom, Dwell, Alarm Interval
          Expanded(
            flex: 5,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'জোনের নাম',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('এরিয়া রেডিয়াস (Radius):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text('${_radius.round()} মিটার', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: _zoneColor)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _presetRadii.map((r) {
                      final sel = (_radius - r).abs() < 1;
                      return ChoiceChip(
                        label: Text('${r.round()}m', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                        selected: sel,
                        selectedColor: _zoneColor,
                        onSelected: (_) => _setRadius(r),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customRadiusCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Custom Radius (30 - 1000 মিটার)',
                            suffixText: 'মিটার',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (v) {
                            final n = double.tryParse(v.trim());
                            if (n != null && n >= 30 && n <= 1000) {
                              setState(() => _radius = n);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Dwell Confirmation (পাশ কাটিয়ে গেলে অযথা চালু হবে না):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _dwellOptions.map((sec) {
                      final sel = _dwellSeconds == sec;
                      final label = sec < 60 ? '$sec সে.' : '${sec ~/ 60} মি.';
                      return ChoiceChip(
                        label: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                        selected: sel,
                        selectedColor: Colors.indigo,
                        onSelected: (_) => setState(() => _dwellSeconds = sec),
                      );
                    }).toList(),
                  ),
                  if (widget.zone.type != ZoneType.mosque) ...[
                    const SizedBox(height: 12),
                    const Text('কতক্ষণ পর পর অ্যালার্ম বাজবে:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: _intervalOptions.map((min) {
                        final sel = _alarmInterval == min;
                        final label = min == 60 ? '১ ঘণ্টা' : (min == 120 ? '২ ঘণ্টা' : '$min মিনিট');
                        return ChoiceChip(
                          label: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                          selected: sel,
                          selectedColor: _zoneColor,
                          onSelected: (_) => setState(() => _alarmInterval = min),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _save,
                    style: FilledButton.styleFrom(backgroundColor: _zoneColor, padding: const EdgeInsets.symmetric(vertical: 13)),
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('লোকেশন ও সার্কেল সেভ করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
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
