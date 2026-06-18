import 'package:flutter_test/flutter_test.dart';
import 'package:watch_face_hub/main.dart';

void main() {
  testWidgets('WatchFace Hub smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const WatchFaceHubApp());
    expect(find.text('WatchFace Hub'), findsWidgets);
  });
}
