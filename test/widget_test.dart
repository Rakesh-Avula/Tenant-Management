import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennent_management/raise_complaint_screen.dart';

void main() {
  testWidgets('Submit a complaint test', (WidgetTester tester) async {
    // Build the RaiseComplaintScreen widget
    await tester.pumpWidget(const MaterialApp(home: RaiseComplaintScreen(tenantId: '',)));

    // Enter title and description
    await tester.enterText(find.byKey(const Key('titleField')), 'Test Complaint');
    await tester.enterText(find.byKey(const Key('descriptionField')), 'Description for the complaint');

    // Tap the submit button
    await tester.tap(find.text('Submit Complaint'));

    // Rebuild and check if submission worked
    await tester.pump();

    // Look for success Snackbar
    expect(find.text('Complaint Submitted Successfully'), findsOneWidget);
  });
}
