class RecyclingProgress {
  const RecyclingProgress({
    required this.percent,
    required this.recycledKg,
    required this.goalKg,
  });

  final int percent;
  final double recycledKg;
  final double goalKg;

  factory RecyclingProgress.fromJson(Map<String, dynamic> json) {
    return RecyclingProgress(
      percent: (json['percent'] as num).toInt(),
      recycledKg: (json['recycledKg'] as num).toDouble(),
      goalKg: (json['goalKg'] as num).toDouble(),
    );
  }
}
