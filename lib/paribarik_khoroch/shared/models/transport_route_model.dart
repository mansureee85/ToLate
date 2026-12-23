import '../enums/transport_mode.dart';

class TransportRouteModel {
  final String id;
  final String fromLocation;
  final String toLocation;
  final List<String> intermediateStops;
  final TransportMode transportMode;
  final double typicalFare;
  final String purpose; // Office, Personal, Family, etc.
  final bool isFavorite;

  TransportRouteModel({
    required this.id,
    required this.fromLocation,
    required this.toLocation,
    this.intermediateStops = const [],
    required this.transportMode,
    this.typicalFare = 0.0,
    this.purpose = 'Office',
    this.isFavorite = false,
  });

  String get routeTitle => '$fromLocation → $toLocation';

  Map<String, dynamic> toMap() => {
    'id': id,
    'fromLocation': fromLocation,
    'toLocation': toLocation,
    'intermediateStops': intermediateStops,
    'transportMode': transportMode.name,
    'typicalFare': typicalFare,
    'purpose': purpose,
    'isFavorite': isFavorite,
  };

  factory TransportRouteModel.fromMap(Map<String, dynamic> map) {
    return TransportRouteModel(
      id: map['id'] ?? '',
      fromLocation: map['fromLocation'] ?? '',
      toLocation: map['toLocation'] ?? '',
      intermediateStops: List<String>.from(map['intermediateStops'] ?? []),
      transportMode: TransportMode.values.firstWhere(
        (e) => e.name == map['transportMode'],
        orElse: () => TransportMode.van,
      ),
      typicalFare: (map['typicalFare'] ?? 0.0).toDouble(),
      purpose: map['purpose'] ?? 'Office',
      isFavorite: map['isFavorite'] ?? false,
    );
  }

  static List<TransportRouteModel> get defaultSavedRoutes => [];
}

