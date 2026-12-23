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

  static List<TransportRouteModel> get defaultSavedRoutes => [
    TransportRouteModel(
      id: 'route_a',
      fromLocation: 'Court Station',
      toLocation: 'Rohanpur Railway Station',
      transportMode: TransportMode.train,
      typicalFare: 35.0,
      purpose: 'Office',
      isFavorite: true,
    ),
    TransportRouteModel(
      id: 'route_b',
      fromLocation: 'Rohanpur Railway Station',
      toLocation: 'Boalia',
      transportMode: TransportMode.van,
      typicalFare: 20.0,
      purpose: 'Office',
      isFavorite: true,
    ),
    TransportRouteModel(
      id: 'route_c',
      fromLocation: 'Boalia',
      toLocation: 'Refugee Para',
      transportMode: TransportMode.van,
      typicalFare: 15.0,
      purpose: 'Office',
      isFavorite: true,
    ),
    TransportRouteModel(
      id: 'route_d',
      fromLocation: 'Rohanpur',
      toLocation: 'Madrasa Mor',
      intermediateStops: ['Gomostapur'],
      transportMode: TransportMode.auto,
      typicalFare: 40.0,
      purpose: 'Office',
      isFavorite: true,
    ),
    TransportRouteModel(
      id: 'route_e',
      fromLocation: 'Madrasa Mor',
      toLocation: 'Refugee Para',
      transportMode: TransportMode.van,
      typicalFare: 20.0,
      purpose: 'Office',
      isFavorite: true,
    ),
  ];
}

