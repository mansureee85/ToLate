enum TransportMode {
  bike,
  train,
  van,
  auto,
  bus,
  cng,
  rickshaw,
  other;

  String get displayName {
    switch (this) {
      case TransportMode.bike:
        return 'Motorbike / Bike';
      case TransportMode.train:
        return 'Train';
      case TransportMode.van:
        return 'Van';
      case TransportMode.auto:
        return 'Auto';
      case TransportMode.bus:
        return 'Bus';
      case TransportMode.cng:
        return 'CNG';
      case TransportMode.rickshaw:
        return 'Rickshaw';
      case TransportMode.other:
        return 'Other';
    }
  }
}

