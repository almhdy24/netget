import 'package:flutter/widgets.dart';
import 'generated/app_localizations.dart';
import 'generated/app_localizations_ar.dart';
import 'generated/app_localizations_en.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get strings =>
      AppLocalizations.of(this) ??
      (Directionality.of(this) == TextDirection.rtl
          ? AppLocalizationsAr()
          : AppLocalizationsEn());
}
