import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:verengai/data/files/library_storage.dart';

void main() {
  late Directory workspace;
  late Directory source;
  late LibraryStorage storage;

  setUp(() {
    workspace = Directory.systemTemp.createTempSync('verengai-lib');
    source = Directory.systemTemp.createTempSync('verengai-src');
    storage = LibraryStorage(rootOverride: workspace);
  });

  tearDown(() {
    workspace.deleteSync(recursive: true);
    if (source.existsSync()) source.deleteSync(recursive: true);
  });

  File seed(String name, [String contents = 'a pdf, honestly']) =>
      File(p.join(source.path, name))..writeAsStringSync(contents);

  group('the tree', () {
    test('creates nested folders', () async {
      final dir = await storage.ensureDirectory(['Business', 'Strategy']);
      expect(dir.existsSync(), isTrue);
      expect(p.relative(dir.path, from: workspace.path), p.join('Business', 'Strategy'));
    });

    test('sanitises every segment on the way down', () async {
      // A slash in a folder name would otherwise become a path separator.
      final dir = await storage.ensureDirectory(['Business/Strategy']);
      expect(p.relative(dir.path, from: workspace.path), 'Business Strategy');
    });

    test('the Inbox is just a folder', () async {
      final inbox = await storage.inbox();
      expect(p.basename(inbox.path), 'Inbox');
      expect(inbox.existsSync(), isTrue);
    });
  });

  group('moving a file in', () {
    test('moves it and removes the original', () async {
      final file = seed('Strategy.pdf');
      final inbox = await storage.inbox();

      final stored = await storage.moveIn(file, inbox, name: 'Strategy.pdf');

      expect(File(stored.path).existsSync(), isTrue);
      expect(file.existsSync(), isFalse, reason: 'one copy only - that is the whole point');
      expect(p.basename(stored.path), 'Strategy.pdf');
    });

    test('keeps the original when asked to', () async {
      final file = seed('Strategy.pdf');
      final inbox = await storage.inbox();

      await storage.moveIn(file, inbox, name: 'Strategy.pdf', deleteSource: false);

      expect(file.existsSync(), isTrue);
    });

    test('reports the hash and size of what landed', () async {
      final file = seed('Strategy.pdf', 'exactly twenty!!');
      final inbox = await storage.inbox();

      final stored = await storage.moveIn(file, inbox, name: 'Strategy.pdf');

      expect(stored.sizeBytes, 16);
      expect(stored.hash, hasLength(64));
      expect(stored.hash, await storage.hashOf(File(stored.path)));
    });

    test('does not overwrite a different file of the same name', () async {
      final inbox = await storage.inbox();
      await storage.moveIn(seed('Strategy.pdf', 'first'), inbox, name: 'Strategy.pdf');
      final second =
          await storage.moveIn(seed('Strategy.pdf', 'second'), inbox, name: 'Strategy.pdf');

      expect(p.basename(second.path), 'Strategy (2).pdf');
      expect(File(p.join(inbox.path, 'Strategy.pdf')).readAsStringSync(), 'first');
    });

    test('sanitises the name it is given', () async {
      final inbox = await storage.inbox();
      final stored =
          await storage.moveIn(seed('x.pdf'), inbox, name: 'Porter: Strategy.pdf');

      expect(p.basename(stored.path), 'Porter Strategy.pdf');
    });

    test('refuses a file that is not there rather than half-doing it', () async {
      final inbox = await storage.inbox();
      final missing = File(p.join(source.path, 'gone.pdf'));

      expect(
        () => storage.moveIn(missing, inbox, name: 'gone.pdf'),
        throwsA(isA<StorageUnavailable>()),
      );
    });
  });

  group('scanning', () {
    test('finds PDFs at any depth, with paths relative to the root', () async {
      final strategy = await storage.ensureDirectory(['Business', 'Strategy']);
      await storage.moveIn(seed('a.pdf'), strategy, name: 'Porter.pdf');
      await storage.moveIn(seed('b.pdf'), await storage.inbox(), name: 'Unfiled.pdf');

      final found = await storage.scan();

      expect(
        found.map((e) => e.relativePath).toSet(),
        {p.join('Business', 'Strategy', 'Porter.pdf'), p.join('Inbox', 'Unfiled.pdf')},
      );
    });

    test('ignores everything that is not a PDF', () async {
      // The folder is the user's. A stray note or photo is none of our business.
      File(p.join(workspace.path, 'notes.txt')).writeAsStringSync('mine');
      File(p.join(workspace.path, 'cover.jpg')).writeAsStringSync('mine');

      expect(await storage.scan(), isEmpty);
      expect(File(p.join(workspace.path, 'notes.txt')).existsSync(), isTrue);
    });

    test('lists directories parents first', () async {
      await storage.ensureDirectory(['Business', 'Strategy']);
      final dirs = await storage.scanDirectories();

      expect(dirs, contains('Business'));
      expect(dirs.indexOf('Business'), lessThan(dirs.indexOf(p.join('Business', 'Strategy'))));
    });
  });

  test('reports size across the whole tree', () async {
    // The old flat listing would have reported only what sat at the top level.
    final nested = await storage.ensureDirectory(['Business']);
    await storage.moveIn(seed('a.pdf', '0123456789'), nested, name: 'a.pdf');
    await storage.moveIn(seed('b.pdf', '01234'), await storage.inbox(), name: 'b.pdf');

    expect(await storage.usedBytes(), 15);
  });
}
