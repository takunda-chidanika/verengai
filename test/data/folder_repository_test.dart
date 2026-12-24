import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/data/repositories/folder_repository.dart';

void main() {
  late AppDatabase db;
  late FolderRepository repository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = FolderRepository(db);
  });
  tearDown(() => db.close());

  /// Business > Strategy > Case studies
  Future<(int, int, int)> buildTree() async {
    final business = await repository.create('Business');
    final strategy = await repository.create('Strategy', parentId: business);
    final cases = await repository.create('Case studies', parentId: strategy);
    return (business, strategy, cases);
  }

  test('recognises a descendant several levels down', () async {
    final (business, _, cases) = await buildTree();
    expect(await repository.isDescendant(candidate: cases, ancestor: business), isTrue);
    expect(await repository.isDescendant(candidate: business, ancestor: cases), isFalse);
  });

  test('refuses to move a folder into its own descendant', () async {
    final (business, _, cases) = await buildTree();

    final moved = await repository.move(business, cases);

    expect(moved, isFalse, reason: 'that move would detach the whole branch from the root');
    expect((await repository.findById(business))!.parentId, isNull);
  });

  test('refuses to move a folder into itself', () async {
    final (business, _, _) = await buildTree();
    expect(await repository.move(business, business), isFalse);
  });

  test('allows a legitimate move', () async {
    final (business, strategy, _) = await buildTree();
    final books = await repository.create('Books');

    expect(await repository.move(strategy, books), isTrue);
    expect((await repository.findById(strategy))!.parentId, books);
    expect((await repository.findById(business))!.parentId, isNull);
  });

  test('builds the breadcrumb path from the root down', () async {
    final (_, _, cases) = await buildTree();
    final path = await repository.pathTo(cases);
    expect(path.map((f) => f.name), ['Business', 'Strategy', 'Case studies']);
  });

  test('a cycle already in the data cannot hang the walk', () async {
    // Written directly, bypassing the repository guard, to simulate a corrupted row.
    final a = await repository.create('A');
    final b = await repository.create('B', parentId: a);
    await db.folderDao.move(a, b);

    expect(await repository.pathTo(b).timeout(const Duration(seconds: 2)), isNotEmpty);
    expect(
      await repository.isDescendant(candidate: a, ancestor: b).timeout(const Duration(seconds: 2)),
      isTrue,
    );
  });
}
