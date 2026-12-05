import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:odot/src/ui/home/speed_dial.dart';

void main() {
  Widget host({
    required bool open,
    required List<String> log,
    VoidCallback? toggle,
  }) => MaterialApp(
    home: Scaffold(
      floatingActionButton: SpeedDialFab(
        open: open,
        onToggle: toggle ?? () => log.add('toggle'),
        onNewTask: () => log.add('task'),
        onNewNote: () => log.add('note'),
        onNoteSettings: () => log.add('settings'),
        noteLabel: "Today's note",
        taskLabel: 'New task',
      ),
    ),
  );

  testWidgets('open fans out New note and New task', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(host(open: true, log: log));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Today's note"));
    await tester.tap(find.text('New task'));
    await tester.tap(find.byTooltip('Choose what New note opens'));
    expect(log, ['note', 'task', 'settings']);
  });

  testWidgets('closed hides the actions from taps', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(host(open: false, log: log));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New task'), warnIfMissed: false);
    expect(log, isEmpty);
    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(log, ['toggle']);
  });
}
