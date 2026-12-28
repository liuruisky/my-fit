/// System health access is out of scope for this local MVP.
///
/// P1 can replace [UnavailableHealthReader] with HealthKit / Health Connect
/// readers. Screens should keep calling this interface and must not import
/// platform health APIs directly.
library;

class HealthSample {
  const HealthSample({
    required this.type,
    required this.value,
    required this.unit,
    required this.measuredAt,
    this.externalId,
  });

  final String type;
  final double value;
  final String unit;
  final DateTime measuredAt;
  final String? externalId;
}

abstract class HealthReader {
  Future<bool> get isAvailable;
  Future<List<HealthSample>> readWeights({
    required DateTime from,
    required DateTime to,
  });
  Future<List<HealthSample>> readActiveEnergy({
    required DateTime from,
    required DateTime to,
  });
}

class UnavailableHealthReader implements HealthReader {
  const UnavailableHealthReader();

  @override
  Future<bool> get isAvailable async => false;

  @override
  Future<List<HealthSample>> readWeights({
    required DateTime from,
    required DateTime to,
  }) async =>
      const [];

  @override
  Future<List<HealthSample>> readActiveEnergy({
    required DateTime from,
    required DateTime to,
  }) async =>
      const [];
}
