// Smoke test for the app shell: the home screen builds and shows the
// 音乐库 tab with the demo playlist. (The template counter test that
// `flutter create` ships references a `MyApp` that does not exist here;
// the app widget is `BakaMusicApp`.)
import 'package:bakamusic_ios/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App boots to the Library tab', (WidgetTester tester) async {
    await tester.pumpWidget(const BakaMusicApp());
    await tester.pump();
    expect(find.text('演示歌单'), findsOneWidget);
  });
}
