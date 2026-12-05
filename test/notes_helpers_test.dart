import 'package:flutter_test/flutter_test.dart';
import 'package:odot/src/ui/notes_screen.dart';

void main() {
  group('notePreview', () {
    test('keeps link labels and drops the target', () {
      expect(
        notePreview('See [Launch plan](?task=abc) today'),
        'See Launch plan today',
      );
    });

    test('drops heading, list and checkbox markers and joins lines', () {
      expect(
        notePreview('# Title\n- [ ] one\n- [x] two\n> quote'),
        'Title · one · two · quote',
      );
    });

    test('is empty for blank text', () {
      expect(notePreview('  \n\n'), '');
    });
  });

  group('noteDayKey', () {
    test('zero-pads month and day', () {
      expect(noteDayKey(DateTime(2026, 1, 5)), '2026-01-05');
    });
  });

  group('dailyNoteLabel', () {
    test('names today and yesterday', () {
      final now = DateTime.now();
      expect(dailyNoteLabel(noteDayKey(now)), 'Today');
      expect(
        dailyNoteLabel(noteDayKey(now.subtract(const Duration(days: 1)))),
        'Yesterday',
      );
    });

    test('falls back to the raw text for a bad day', () {
      expect(dailyNoteLabel('not-a-day'), 'not-a-day');
    });
  });
}
