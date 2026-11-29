import 'package:flutter_test/flutter_test.dart';
import 'package:student_task_manager/main.dart';

void main() {
  testWidgets('StudyFlow app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const StudentTaskManagerApp());
    await tester.pump();

    expect(find.byType(StudentTaskManagerApp), findsOneWidget);
  });
}
