import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendsnap/features/scan/bloc/scan_bloc.dart';
import 'package:spendsnap/features/scan/data/receipt_image.dart';
import 'package:spendsnap/features/scan/data/scan_result.dart';
import 'package:spendsnap/features/scan/view/scan_page.dart';

class MockScanBloc extends MockBloc<ScanEvent, ScanState> implements ScanBloc {}

void main() {
  final image = ReceiptImage(bytes: Uint8List(4), name: 'recu.png');
  final result = ScanResult(
    merchant: 'Marjane',
    amount: 1234.5,
    date: DateTime(2026, 12, 13),
    category: 'Courses',
    confidence: const {
      'merchant': 0.95,
      'total': 0.6,
      'date': 0.9,
      'currency': 0.9,
      'category': 0.9,
    },
    ocrText: 'MARJANE\nTOTAL 1234.50',
  );
  late MockScanBloc bloc;

  setUpAll(() => registerFallbackValue(const ScanReset()));
  setUp(() => bloc = MockScanBloc());

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => bloc.state).thenReturn(
      ScanState(step: ScanStep.review, image: image, result: result),
    );
    await tester.pumpWidget(
      BlocProvider<ScanBloc>.value(
        value: bloc,
        child: const MaterialApp(home: ScanPage()),
      ),
    );
  }

  final save = find.text('Enregistrer la dépense');

  testWidgets('prefills the fields and shows their confidence', (tester) async {
    await pump(tester);

    expect(find.text('Marjane'), findsOneWidget);
    expect(find.text('1234,50'), findsOneWidget);
    expect(find.text('13 déc. 2026'), findsOneWidget);
    // One in the legend plus one under each field: VAT was not read.
    expect(find.text('Lecture fiable'), findsNWidgets(5));
    expect(find.text('À vérifier'), findsNWidgets(2));
    expect(find.text('Non lu, à compléter'), findsNWidgets(2));
    expect(find.textContaining('TOTAL 1234.50'), findsNothing);

    await tester.tap(find.text('Texte lu sur le reçu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('TOTAL 1234.50'), findsOneWidget);
  });

  testWidgets('sends the corrected values', (tester) async {
    await pump(tester);

    await tester.enterText(find.byKey(const Key('amount')), '1 300,25');
    await tester.tap(save);

    final event =
        verify(() => bloc.add(captureAny())).captured.single
            as ScanSaveRequested;
    expect(event.draft.amount, 1300.25);
    expect(event.draft.merchant, 'Marjane');
    expect(event.draft.source, 'ocr');
  });

  testWidgets('blocks an empty merchant', (tester) async {
    await pump(tester);

    await tester.enterText(find.byKey(const Key('merchant')), ' ');
    await tester.tap(save);
    await tester.pump();

    expect(find.text('Entrez le marchand'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });
}
