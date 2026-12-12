/// Durable per-file controls. Older tasks use the defaults.
class TransferOptions {
  final String? folder;
  final int priority;
  final int speedLimit;
  final bool chargingOnly;
  final bool keepFileName;
  final String? finalizingPath;

  const TransferOptions({
    this.folder,
    this.priority = 0,
    this.speedLimit = 0,
    this.chargingOnly = false,
    this.keepFileName = false,
    this.finalizingPath,
  });

  TransferOptions withFinalizingPath(String? path) => TransferOptions(
    folder: folder,
    priority: priority,
    speedLimit: speedLimit,
    chargingOnly: chargingOnly,
    keepFileName: keepFileName,
    finalizingPath: path,
  );

  Map<String, Object?> toJson() => {
    if (folder != null) 'folder': folder,
    if (priority != 0) 'priority': priority,
    if (speedLimit > 0) 'speedLimit': speedLimit,
    if (chargingOnly) 'chargingOnly': true,
    if (keepFileName) 'keepFileName': true,
    if (finalizingPath != null) 'finalizingPath': finalizingPath,
  };

  factory TransferOptions.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return const TransferOptions();
    final folder = value['folder'];
    final priority = value['priority'];
    final speed = value['speedLimit'];
    final destination = value['finalizingPath'];
    return TransferOptions(
      folder: folder is String ? folder : null,
      priority: priority is int ? priority.clamp(0, 2) : 0,
      speedLimit: speed is int ? speed.clamp(0, 100 * 1024 * 1024) : 0,
      chargingOnly: value['chargingOnly'] == true,
      keepFileName: value['keepFileName'] == true,
      finalizingPath: destination is String ? destination : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TransferOptions &&
      other.folder == folder &&
      other.priority == priority &&
      other.speedLimit == speedLimit &&
      other.chargingOnly == chargingOnly &&
      other.keepFileName == keepFileName &&
      other.finalizingPath == finalizingPath;

  @override
  int get hashCode => Object.hash(
    folder,
    priority,
    speedLimit,
    chargingOnly,
    keepFileName,
    finalizingPath,
  );
}
