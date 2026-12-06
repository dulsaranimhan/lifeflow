/// When the user has the most energy, picked in Profile.
enum EnergyType { morning, night, balanced }

/// How much energy the user probably has right now.
enum EnergyLevel { high, medium, low }

/// A task this long or shorter counts as a light task for low-energy hours.
const lightTaskMaxMin = 30;

/// Energy at [time] for a [type] of person:
///
/// - morning person: high 6 AM–12 PM, medium 12–5 PM, low otherwise
/// - night owl: high 6 PM–2 AM, medium 12–6 PM, low 2 AM–12 PM
/// - balanced: always medium (energy doesn't change the order)
EnergyLevel energyAt(EnergyType type, DateTime time) {
  final h = time.hour;
  return switch (type) {
    EnergyType.balanced => EnergyLevel.medium,
    EnergyType.morning =>
      h >= 6 && h < 12
          ? EnergyLevel.high
          : h >= 12 && h < 17
          ? EnergyLevel.medium
          : EnergyLevel.low,
    EnergyType.night =>
      h >= 18 || h < 2
          ? EnergyLevel.high
          : h >= 12
          ? EnergyLevel.medium
          : EnergyLevel.low,
  };
}

EnergyType energyTypeFromName(String? name) => EnergyType.values.firstWhere(
  (t) => t.name == name,
  orElse: () => EnergyType.balanced,
);

String energyTypeLabel(EnergyType type) => switch (type) {
  EnergyType.morning => 'Morning person',
  EnergyType.night => 'Night owl',
  EnergyType.balanced => 'Balanced',
};
