import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendsnap/core/api/api_exception.dart';
import 'package:spendsnap/features/expenses/data/expense.dart';
import 'package:spendsnap/features/expenses/data/expenses_repository.dart';
import 'package:spendsnap/features/scan/bloc/scan_bloc.dart';
import 'package:spendsnap/features/scan/data/receipt_image.dart';
import 'package:spendsnap/features/scan/data/scan_repository.dart';
import 'package:spendsnap/features/scan/data/scan_result.dart';

class MockScanRepository extends Mock implements ScanRepository {}

class MockExpensesRepository extends Mock implements ExpensesRepository {}

void main() {
  final png = ReceiptImage(
    bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0, 0]),
    name: 'recu.png',
  );
  const result = ScanResult(merchant: 'Marjane', amount: 276.72);
  final draft = ExpenseDraft(
    merchant: 'Marjane',
    amount: 276.72,
    date: DateTime(2026, 12, 13),
    category: 'Courses',
  );
  final saved = Expense(
    id: 7,
    merchant: 'Marjane',
    amount: 276.72,
    date: DateTime(2026, 12, 13),
    category: 'Courses',
  );
  late MockScanRepository scans;
  late MockExpensesRepository expenses;

  setUpAll(() {
    registerFallbackValue(png);
    registerFallbackValue(draft);
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    scans = MockScanRepository();
    expenses = MockExpensesRepository();
  });

  ScanBloc build() => ScanBloc(repository: scans, expenses: expenses);

  void picks(ReceiptImage? image) =>
      when(() => scans.pick(ReceiptSource.gallery))
          .thenAnswer((_) async => image);

  const request = ScanImageRequested(ReceiptSource.gallery);

  blocTest<ScanBloc, ScanState>(
    'previews the chosen picture',
    setUp: () => picks(png),
    build: build,
    act: (bloc) => bloc.add(request),
    expect: () => [ScanState(step: ScanStep.preview, image: png)],
  );

  blocTest<ScanBloc, ScanState>(
    'refuses a picture over 5 MB',
    setUp: () => picks(
      ReceiptImage(
        bytes: Uint8List(ReceiptImage.maxBytes + 1),
        name: 'gros.png',
      ),
    ),
    build: build,
    act: (bloc) => bloc.add(request),
    expect: () => const [ScanState(error: ScanBloc.tooBig)],
  );

  blocTest<ScanBloc, ScanState>(
    'refuses another format',
    setUp: () => picks(
      ReceiptImage(bytes: Uint8List.fromList([1, 2, 3]), name: 'a.gif'),
    ),
    build: build,
    act: (bloc) => bloc.add(request),
    expect: () => const [ScanState(error: ScanBloc.badFormat)],
  );

  blocTest<ScanBloc, ScanState>(
    'opens the review with what was read',
    setUp: () => when(() => scans.scan(png)).thenAnswer((_) async => result),
    build: build,
    seed: () => ScanState(step: ScanStep.preview, image: png),
    act: (bloc) => bloc.add(const ScanSubmitted()),
    expect: () => [
      ScanState(step: ScanStep.scanning, image: png),
      ScanState(step: ScanStep.review, image: png, result: result),
    ],
  );

  blocTest<ScanBloc, ScanState>(
    'offers manual entry when the receipt cannot be read',
    setUp: () =>
        when(() => scans.scan(png))
            .thenThrow(const ApiException('illisible', statusCode: 422)),
    build: build,
    seed: () => ScanState(step: ScanStep.preview, image: png),
    act: (bloc) async {
      bloc.add(const ScanSubmitted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const ScanManualRequested());
    },
    expect: () => [
      ScanState(step: ScanStep.scanning, image: png),
      ScanState(
        step: ScanStep.preview,
        image: png,
        error: ScanBloc.unreadable,
        manualOffered: true,
      ),
      ScanState(step: ScanStep.review, image: png),
    ],
  );

  blocTest<ScanBloc, ScanState>(
    'saves the expense with its picture',
    setUp: () {
      when(() => expenses.create(draft)).thenAnswer((_) async => saved);
      when(() => expenses.attachReceipt(7, any(), any()))
          .thenAnswer((_) async {});
    },
    build: build,
    seed: () => ScanState(step: ScanStep.review, image: png, result: result),
    act: (bloc) => bloc.add(ScanSaveRequested(draft)),
    expect: () => [
      ScanState(step: ScanStep.saving, image: png, result: result),
      ScanState(step: ScanStep.saved, expense: saved),
    ],
    verify: (_) =>
        verify(() => expenses.attachReceipt(7, png.bytes, png.name)).called(1),
  );

  blocTest<ScanBloc, ScanState>(
    'does not create twice when only the picture fails',
    setUp: () {
      when(() => expenses.create(draft)).thenAnswer((_) async => saved);
      when(() => expenses.attachReceipt(7, any(), any()))
          .thenThrow(const ApiException('hors ligne'));
    },
    build: build,
    seed: () => ScanState(step: ScanStep.review, image: png, result: result),
    act: (bloc) => bloc.add(ScanSaveRequested(draft)),
    skip: 1,
    expect: () => [
      isA<ScanState>()
          .having((s) => s.step, 'step', ScanStep.saved)
          .having((s) => s.error, 'error', contains('hors ligne')),
    ],
  );
}
