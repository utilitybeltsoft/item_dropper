import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/common/after_frame.dart';

void main() {
  testWidgets('checks live owner and request validity when the frame ends', (
    tester,
  ) async {
    late BuildContext owner;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          owner = context;
          return const SizedBox.shrink();
        },
      ),
    );
    var generation = 0;
    final calls = <String>[];
    final request = generation;
    afterFrame(
      () => owner.mounted && request == generation,
      () => calls.add('stale'),
    );
    generation++;
    afterFrame(() => owner.mounted, () => calls.add('active'));
    tester.binding.scheduleFrame();
    await tester.pump();
    expect(calls, ['active']);

    afterFrame(() => owner.mounted, () => calls.add('unmounted'));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(calls, ['active']);
  });
}
