/// Configuration schedule for automated queue start/stop execution.
class QueueSchedule {
  final String queueName;
  final int startHour;
  final int startMinute;
  final int stopHour;
  final int stopMinute;
  final bool isEnabled;

  const QueueSchedule({
    required this.queueName,
    required this.startHour,
    required this.startMinute,
    required this.stopHour,
    required this.stopMinute,
    this.isEnabled = true,
  });

  String get formattedStartTime =>
      '${startHour.toString().padLeft(2, '0')}:${startMinute.toString().padLeft(2, '0')}';
  String get formattedStopTime =>
      '${stopHour.toString().padLeft(2, '0')}:${stopMinute.toString().padLeft(2, '0')}';
  Map<String, Object> toJson() => {
    'queueName': queueName,
    'startHour': startHour,
    'startMinute': startMinute,
    'stopHour': stopHour,
    'stopMinute': stopMinute,
    'isEnabled': isEnabled,
  };

  static QueueSchedule? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final name = value['queueName'];
    final startHour = value['startHour'];
    final startMinute = value['startMinute'];
    final stopHour = value['stopHour'];
    final stopMinute = value['stopMinute'];
    if (name is! String ||
        name.isEmpty ||
        startHour is! int ||
        startHour < 0 ||
        startHour >= 24 ||
        stopHour is! int ||
        stopHour < 0 ||
        stopHour >= 24 ||
        startMinute is! int ||
        startMinute < 0 ||
        startMinute >= 60 ||
        stopMinute is! int ||
        stopMinute < 0 ||
        stopMinute >= 60) {
      return null;
    }
    return QueueSchedule(
      queueName: name,
      startHour: startHour,
      startMinute: startMinute,
      stopHour: stopHour,
      stopMinute: stopMinute,
      isEnabled: value['isEnabled'] == true,
    );
  }

  bool contains(DateTime localTime) {
    final minute = localTime.hour * 60 + localTime.minute;
    final start = startHour * 60 + startMinute;
    final stop = stopHour * 60 + stopMinute;
    if (start == stop) return true;
    return start < stop
        ? minute >= start && minute < stop
        : minute >= start || minute < stop;
  }
}
