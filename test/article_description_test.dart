import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:astroled_ofc/custom_code/article_description.dart';

void main() {
  test('Optional description handles missing, blank and API casing', () {
    for (final row in [null, {}, {'U_AppDesc2': null}, {'U_AppDesc2': '  '}]) {
      expect(additionalArticleDescription(row), '');
    }
    expect(additionalArticleDescription({'U_AppDesc2': ' Luz cálida '}), 'Luz cálida');
    expect(additionalArticleDescription({'u_AppDesc2': '3000 K'}), '3000 K');
  });

  testWidgets('Additional description is visible and disappears for next empty article', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
        ArticleDescription({'U_AppDesc2': 'Luz cálida 3000 K'}))));
    expect(find.text('Luz cálida 3000 K'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
        ArticleDescription({}))));
    expect(find.byType(Text), findsNothing);
  });
}
