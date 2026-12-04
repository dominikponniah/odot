import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:odot/src/app_state.dart';
import 'package:odot/src/ui/home/sync_chip.dart';
import 'package:odot/src/ui/widgets.dart';

void main() {
  testWidgets('completion control announces priority and toggles', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskCheck(
            done: false,
            priority: 2,
            onChanged: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('high priority')), findsOneWidget);
    await tester.tap(find.byType(TaskCheck));
    expect(tapped, isTrue);
    semantics.dispose();
  });

  testWidgets('sync chip renders a compact status', (tester) async {
    final state = AppState();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeSyncChip(state: state, onTap: () {}),
        ),
      ),
    );
    expect(find.textContaining('Syncing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
