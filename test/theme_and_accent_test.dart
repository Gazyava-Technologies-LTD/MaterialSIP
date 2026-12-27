import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:materialsip/app/theme.dart';
import 'package:materialsip/app/windows_accent.dart';
import 'package:materialsip/l10n/app_localizations.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final bright = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  group('WindowsAccentColor', () {
    test('decodes ABGR DWM AccentColor dword accurately', () {
      // 0xFF0C63F7 -> R=0xF7, G=0x63, B=0x0C (#F7630C)
      final color = WindowsAccentColor.fromAbgrDword(0xFF0C63F7);
      expect(color, const Color(0xFFF7630C));
    });

    test('decodes ARGB ColorizationColor dword accurately', () {
      final color = WindowsAccentColor.fromArgbDword(0xC4F7630C);
      expect(color, const Color(0xFFF7630C));
    });
  });

  group('MaterialSipTheme', () {
    for (final brightness in Brightness.values) {
      for (final variant in [
        DynamicSchemeVariant.expressive,
        DynamicSchemeVariant.vibrant,
        DynamicSchemeVariant.tonalSpot,
        DynamicSchemeVariant.fidelity,
      ]) {
        test('preserves WCAG AA contrast ($brightness / $variant)', () {
          final theme = MaterialSipTheme.build(
            brightness: brightness,
            seedColor: const Color(0xFFF7630C),
            variant: variant,
          );
          final tokens = theme.extension<MaterialSipTokens>()!;
          expect(
            _contrastRatio(tokens.callAccept, tokens.onCallAccept),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            _contrastRatio(
              tokens.callAcceptContainer,
              tokens.onCallAcceptContainer,
            ),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            _contrastRatio(
              tokens.statusOnlineContainer,
              tokens.onStatusOnlineContainer,
            ),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            _contrastRatio(
              tokens.statusWarningContainer,
              tokens.onStatusWarningContainer,
            ),
            greaterThanOrEqualTo(4.5),
          );
        });
      }
    }
  });

  group('AppLocalizations', () {
    test('supports ru, en, and lv locales', () async {
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final ru = await AppLocalizations.delegate.load(const Locale('ru'));
      final lv = await AppLocalizations.delegate.load(const Locale('lv'));

      expect(en.navDialer, 'Keypad');
      expect(ru.navDialer, 'Набор');
      expect(lv.navDialer, 'Tastatūra');
      expect(lv.callStateConference(3), 'Konference (3)');
    });
  });
}
