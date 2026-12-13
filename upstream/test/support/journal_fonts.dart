import 'package:flutter/services.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

/// Use the shipped metrics when checking wrapping and above-fold content.
/// Flutter's test typeface otherwise gives every glyph a full em of width.
Future<void> loadJournalFonts() async {
  final sans = FontLoader(JournalPalette.sans);
  for (final weight in ['regular', 'medium', 'bold', 'black']) {
    sans.addFont(rootBundle.load('fonts/modern/roboto-$weight.ttf'));
  }
  final display = FontLoader(JournalPalette.display)
    ..addFont(rootBundle.load('fonts/anton/Anton-Regular.ttf'));
  final serif = FontLoader(JournalPalette.serif)
    ..addFont(rootBundle.load('fonts/journal/LibreBaskerville-Variable.ttf'));
  final mono = FontLoader('SourceCodePro')
    ..addFont(rootBundle.load('fonts/SourceCodePro-Regular.ttf'));
  await Future.wait([sans.load(), display.load(), serif.load(), mono.load()]);
}
