import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/features/profile/presentation/screens/mistake_review_screen.dart';
import 'package:prashnix/features/profile/presentation/providers/mistake_provider.dart';
import 'package:prashnix/features/profile/presentation/providers/subject_analytics_provider.dart';

void main() {
  testWidgets('MistakeReviewScreen defaults to Tab 1 (Mistake Bank) instead of Heatmap', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: MistakeReviewScreen(), // default initialTab should be 1
        ),
      ),
    );
    await tester.pump();

    // Verify AppBar title shows 'Mistake Bank' (Tab 1), NOT 'कच्चे विषय Heatmap' (Tab 0)
    expect(find.text('Mistake Bank'), findsOneWidget);
    expect(find.text('कच्चे विषय Heatmap'), findsNothing);

    // Verify 'कच्चे विषय (Heatmap)' empty state is NOT shown
    expect(find.text('अजून पुरेसा डेटा नाही'), findsNothing);
  });

  testWidgets('MistakeReviewScreen supports initialTab = 0 when explicitly requested', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: MistakeReviewScreen(initialTab: 0),
        ),
      ),
    );
    await tester.pump();

    // Verify AppBar title shows 'कच्चे विषय Heatmap' (Tab 0)
    expect(find.text('कच्चे विषय Heatmap'), findsOneWidget);
    expect(find.text('Mistake Bank'), findsNothing);
  });

  testWidgets('Switching tabs between Heatmap and Mistake Bank works smoothly', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: MistakeReviewScreen(initialTab: 1),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Mistake Bank'), findsOneWidget);

    // Tap on Heatmap tab
    await tester.tap(find.text('कच्चे विषय (Heatmap)'));
    await tester.pump();

    expect(find.text('कच्चे विषय Heatmap'), findsOneWidget);

    // Tap back on Mistakes tab
    await tester.tap(find.byIcon(Icons.replay_rounded).first);
    await tester.pump();

    expect(find.text('Mistake Bank'), findsOneWidget);
  });
}
