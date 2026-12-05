import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:odot/src/ui/notes_field.dart';

void main() {
  testWidgets('notes render a checklist and a tap writes the Markdown', (
    tester,
  ) async {
    final controller = TextEditingController(text: '- [ ] one\n- [x] two');
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: NotesField(controller: controller, onSave: () async => saves++),
        ),
      ),
    );
    expect(find.byIcon(Icons.check_box_outline_blank_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check_box_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.check_box_outline_blank_rounded));
    await tester.pump();
    expect(controller.text, '- [x] one\n- [x] two');
    expect(saves, 1);
  });

  testWidgets('notes headings and bold are rendered, not shown as markup', (
    tester,
  ) async {
    final controller = TextEditingController(
      text: '# Heading\n\nA **bold** line.',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: NotesField(controller: controller, onSave: () async {}),
        ),
      ),
    );
    expect(find.text('Heading'), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
  });

  testWidgets('an empty note opens in the editor and Preview renders it', (
    tester,
  ) async {
    final controller = TextEditingController();
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: NotesField(controller: controller, onSave: () async => saves++),
        ),
      ),
    );
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), '- [ ] write tests');
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    expect(saves, greaterThanOrEqualTo(1));
    expect(find.byType(TextField), findsNothing);
    expect(find.byIcon(Icons.check_box_outline_blank_rounded), findsOneWidget);
  });

  group('MarkdownEdit', () {
    TextEditingController field(String text, int base, [int? extent]) =>
        TextEditingController.fromValue(
          TextEditingValue(
            text: text,
            selection: TextSelection(
              baseOffset: base,
              extentOffset: extent ?? base,
            ),
          ),
        );

    test('wrap adds then removes markers around a selection', () {
      final c = field('hello world', 0, 5);
      MarkdownEdit.wrap(c, '**', '**');
      expect(c.text, '**hello** world');
      expect(c.selection, const TextSelection(baseOffset: 2, extentOffset: 7));
      MarkdownEdit.wrap(c, '**', '**');
      expect(c.text, 'hello world');
      expect(c.selection, const TextSelection(baseOffset: 0, extentOffset: 5));
    });

    test('wrap with no selection leaves the caret between the markers', () {
      final c = field('ab', 1);
      MarkdownEdit.wrap(c, '**', '**');
      expect(c.text, 'a****b');
      expect(c.selection.baseOffset, 3);
    });

    test('heading toggles on the whole line, wherever the caret is', () {
      final c = field('title', 2);
      MarkdownEdit.linePrefix(c, '## ');
      expect(c.text, '## title');
      MarkdownEdit.linePrefix(c, '## ');
      expect(c.text, 'title');
    });

    test('list prefixes replace each other across several lines', () {
      final c = field('a\nb', 0, 3);
      MarkdownEdit.linePrefix(c, '- ');
      expect(c.text, '- a\n- b');
      MarkdownEdit.linePrefix(c, '- [ ] ');
      expect(c.text, '- [ ] a\n- [ ] b');
    });

    test('numbered list counts up', () {
      final c = field('a\nb\nc', 0, 5);
      MarkdownEdit.linePrefix(c, '1. ');
      expect(c.text, '1. a\n2. b\n3. c');
    });

    test('indent and outdent move the line and keep the caret on it', () {
      final c = field('- a', 3);
      MarkdownEdit.indent(c);
      expect(c.text, '  - a');
      expect(c.selection.baseOffset, 5);
      MarkdownEdit.indent(c, outdent: true);
      expect(c.text, '- a');
    });
  });
}
