import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/guard.dart';
import 'expense.dart';
import 'expense_filters.dart';

class ExpensesRepository {
  ExpensesRepository({required ApiClient apiClient}) : _api = apiClient;

  static const pageSize = 20;

  final ApiClient _api;
  final _changes = StreamController<void>.broadcast();
  final _receipts = <int, Uint8List>{};

  /// Fires after an expense was created, changed or removed.
  Stream<void> get changes => _changes.stream;

  /// For changes made elsewhere, such as a new budget.
  void notifyChanged() => _changes.add(null);

  Future<ExpensePage> list({
    int page = 1,
    int size = pageSize,
    ExpenseFilters filters = const ExpenseFilters(),
  }) async => ExpensePage.fromJson(
    await guard(
      () => _api.dio.get<Map<String, dynamic>>(
        '/expenses',
        queryParameters: {
          ...filters.toQuery(),
          'page': page,
          'page_size': size,
        },
      ),
    ),
  );

  Future<Expense> get(int id) async => Expense.fromJson(
    await guard(() => _api.dio.get<Map<String, dynamic>>('/expenses/$id')),
  );

  Future<Expense> create(ExpenseDraft draft) async {
    final data = await guard(
      () => _api.dio.post<Map<String, dynamic>>(
        '/expenses',
        data: draft.toJson(),
      ),
    );
    _changes.add(null);
    return Expense.fromJson(data);
  }

  Future<Expense> update(int id, ExpenseDraft draft) async {
    final data = await guard(
      () => _api.dio.patch<Map<String, dynamic>>(
        '/expenses/$id',
        data: draft.toUpdateJson(),
      ),
    );
    _changes.add(null);
    return Expense.fromJson(data);
  }

  Future<void> delete(int id) async {
    await guard(() => _api.dio.delete<dynamic>('/expenses/$id'));
    _receipts.remove(id);
    _changes.add(null);
  }

  Future<void> attachReceipt(int id, Uint8List bytes, String filename) async {
    await guard(
      () => _api.dio.put<Map<String, dynamic>>(
        '/expenses/$id/receipt',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(bytes, filename: filename),
        }),
      ),
    );
    _receipts[id] = bytes;
    _changes.add(null);
  }

  /// Receipt picture, fetched with the token and kept for this session.
  Future<Uint8List> receipt(int id) async =>
      _receipts[id] ??= Uint8List.fromList(
        await guard(
          () => _api.dio.get<List<int>>(
            '/expenses/$id/receipt',
            options: Options(responseType: ResponseType.bytes),
          ),
        ),
      );

  /// Forgets the cached pictures, for instance when the user signs out.
  void clearCache() => _receipts.clear();
}
