import 'package:flutter/material.dart';
import 'design_tokens.dart';

class NetGetStatusColors extends ThemeExtension<NetGetStatusColors> {
  final Color downloading;
  final Color paused;
  final Color queued;
  final Color completed;
  final Color failed;
  final Color warning;

  const NetGetStatusColors({
    required this.downloading,
    required this.paused,
    required this.queued,
    required this.completed,
    required this.failed,
    required this.warning,
  });

  static const light = NetGetStatusColors(
    downloading: Color(0xFF17634D),
    paused: Color(0xFF8B4C16),
    queued: Color(0xFF4D625A),
    completed: Color(0xFF28652F),
    failed: Color(0xFFA92936),
    warning: Color(0xFF8B4C16),
  );

  static const dark = NetGetStatusColors(
    downloading: Color(0xFF83E5BA),
    paused: Color(0xFFFBBF24),
    queued: Color(0xFFACC4BA),
    completed: Color(0xFFA6D892),
    failed: Color(0xFFF87171),
    warning: Color(0xFFFBBF24),
  );

  @override
  NetGetStatusColors copyWith({
    Color? downloading,
    Color? paused,
    Color? queued,
    Color? completed,
    Color? failed,
    Color? warning,
  }) {
    return NetGetStatusColors(
      downloading: downloading ?? this.downloading,
      paused: paused ?? this.paused,
      queued: queued ?? this.queued,
      completed: completed ?? this.completed,
      failed: failed ?? this.failed,
      warning: warning ?? this.warning,
    );
  }

  @override
  NetGetStatusColors lerp(ThemeExtension<NetGetStatusColors>? other, double t) {
    if (other is! NetGetStatusColors) return this;
    return NetGetStatusColors(
      downloading: Color.lerp(downloading, other.downloading, t) ?? downloading,
      paused: Color.lerp(paused, other.paused, t) ?? paused,
      queued: Color.lerp(queued, other.queued, t) ?? queued,
      completed: Color.lerp(completed, other.completed, t) ?? completed,
      failed: Color.lerp(failed, other.failed, t) ?? failed,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
    );
  }
}

extension NetGetThemeDataX on ThemeData {
  NetGetStatusColors get statusColors =>
      extension<NetGetStatusColors>() ??
      (brightness == Brightness.dark
          ? NetGetStatusColors.dark
          : NetGetStatusColors.light);
}

class NetGetTheme {
  static const brandNavy = Color(0xFF102522);
  static const brandDeepNavy = Color(0xFF0D1B18);
  static const brandCyan = Color(0xFF83E5BA);
  static const brandBlue = Color(0xFF17634D);
  static const brandGreen = Color(0xFF28652F);
  static const brandWhite = Color(0xFFF4FBF7);

  static const primaryBlue = brandBlue;
  static const accentCyan = brandCyan;
  static const successGreen = brandGreen;
  static const warningAmber = Color(0xFF8B4C16);
  static const errorRed = Color(0xFFA92936);

  static ThemeData lightTheme() => _build(
    const ColorScheme.light(
      primary: brandBlue,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD7F1E4),
      onPrimaryContainer: Color(0xFF123E32),
      secondary: Color(0xFF475F56),
      secondaryContainer: Color(0xFFE3EFE8),
      onSecondaryContainer: Color(0xFF263E35),
      tertiary: brandGreen,
      error: errorRed,
      surface: Color(0xFFF8FBF8),
      onSurface: brandNavy,
      onSurfaceVariant: Color(0xFF425950),
      surfaceContainerLow: Color(0xFFEFF5F0),
      surfaceContainerHigh: Color(0xFFE5EFE8),
      surfaceContainerHighest: Color(0xFFDFEAE2),
      outline: Color(0xFF768E81),
      outlineVariant: Color(0xFFCBDAD1),
    ),
    NetGetStatusColors.light,
  );

  static ThemeData darkTheme() => _build(
    const ColorScheme.dark(
      primary: brandCyan,
      onPrimary: brandNavy,
      primaryContainer: Color(0xFF214E3E),
      onPrimaryContainer: Color(0xFFB4F3D5),
      secondary: Color(0xFFACC4BA),
      secondaryContainer: Color(0xFF284137),
      onSecondaryContainer: Color(0xFFD5E8DD),
      tertiary: Color(0xFFA6D892),
      error: Color(0xFFFFA8AC),
      surface: Color(0xFF142522),
      onSurface: brandWhite,
      onSurfaceVariant: Color(0xFFB4C9BF),
      surfaceContainerLow: brandDeepNavy,
      surfaceContainerHigh: Color(0xFF1C332C),
      surfaceContainerHighest: Color(0xFF263D35),
      outline: Color(0xFF829D90),
      outlineVariant: Color(0xFF385148),
    ),
    NetGetStatusColors.dark,
  );

  static ThemeData _build(ColorScheme scheme, NetGetStatusColors statuses) {
    const radius = BorderRadius.all(Radius.circular(ThreadTokens.radiusXs));
    const shape = RoundedRectangleBorder(borderRadius: radius);
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final buttons = const ButtonStyle(shape: WidgetStatePropertyAll(shape));
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: scheme.outline),
    );
    return base.copyWith(
      splashFactory: InkRipple.splashFactory,
      scaffoldBackgroundColor: scheme.surfaceContainerLow,
      extensions: [statuses],
      textTheme: base.textTheme.copyWith(
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        labelLarge: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        toolbarHeight: 56,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        shape: shape.copyWith(side: BorderSide(color: scheme.outlineVariant)),
      ),
      dialogTheme: DialogThemeData(
        shape: shape,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        shape: shape,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        shape: shape,
        color: scheme.surfaceContainerHigh,
      ),
      filledButtonTheme: FilledButtonThemeData(style: buttons),
      outlinedButtonTheme: OutlinedButtonThemeData(style: buttons),
      textButtonTheme: TextButtonThemeData(style: buttons),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 1,
        shape: shape,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        linearMinHeight: 4,
        borderRadius: BorderRadius.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: shape,
        side: BorderSide(color: scheme.outlineVariant),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}
