import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pocketvault/features/document/data/document.dart';

final isarProvider = Provider<Isar>((ref) {
  throw UnimplementedError('isarProvider must be overridden in ProviderScope');
});

Future<Isar> openIsar() async {
  final dir = await getApplicationDocumentsDirectory();
  final existing = Isar.getInstance('pocketvault');
  if (existing != null) return existing;
  return Isar.open(
    [DocumentSchema],
    directory: dir.path,
    name: 'pocketvault',
  );
}
