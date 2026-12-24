import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/data/db/app_database.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart';

/// The upgrade that moved the library out of app-private storage.
///
/// v1 let a document sit in no folder at all; v2 requires every document to be in one, because
/// every document is now a file in a real directory. The risk in that change is losing rows, so
/// this asserts nothing is dropped and everything unfiled lands in the Inbox.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('the schema itself upgrades cleanly', () async {
    final connection = await verifier.startAt(1);
    final db = AppDatabase(connection);

    await verifier.migrateAndValidate(db, 2);
    await db.close();
  });

  test('documents with no folder land in the Inbox, and none are lost', () async {
    final schema = await verifier.schemaAt(1);

    // Three documents as v1 allowed them: two unfiled, one in a folder.
    final v1 = schema.newConnection();
    final old = DatabaseAtV1(v1);
    final folderId = await old.into(old.folders).insert(
          RawValuesInsertable({'name': Variable('Business')}),
        );
    for (final (title, hash, folder) in [
      ('Unfiled One', 'hash-1', null),
      ('Unfiled Two', 'hash-2', null),
      ('Filed', 'hash-3', folderId),
    ]) {
      await old.into(old.documents).insert(
            RawValuesInsertable({
              'title': Variable(title),
              'file_name': Variable('$title.pdf'),
              'file_path': Variable('/data/app/$hash.pdf'),
              'file_hash': Variable(hash),
              'file_size_bytes': Variable(1024),
              if (folder != null) 'folder_id': Variable(folder),
            }),
          );
    }
    await old.close();

    // Upgrade.
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);

    final documents = await db.documentDao.allDocuments();
    expect(documents, hasLength(3), reason: 'an upgrade must not lose a single row');

    final inbox = await db.folderDao.findSystemFolder();
    expect(inbox, isNotNull, reason: 'the Inbox has to exist before anything can point at it');
    expect(inbox!.name, AppDatabase.inboxFolderName);

    final unfiled = documents.where((d) => d.title.startsWith('Unfiled'));
    expect(unfiled, hasLength(2));
    for (final document in unfiled) {
      expect(document.folderId, inbox.id, reason: 'nothing may be left without a directory');
    }

    // A document that already had a folder keeps it.
    final filed = documents.firstWhere((d) => d.title == 'Filed');
    expect(filed.folderId, folderId);
    expect(filed.folderId, isNot(inbox.id));

    // The new columns exist and start empty.
    expect(documents.every((d) => d.missingSince == null), isTrue);

    await db.close();
  });

  test('annotations survive the table rebuild', () async {
    // folderId going NOT NULL rebuilds the documents table, which is exactly the operation that
    // could take foreign-keyed rows with it if the ordering were wrong.
    final schema = await verifier.schemaAt(1);
    final v1 = schema.newConnection();
    final old = DatabaseAtV1(v1);

    final documentId = await old.into(old.documents).insert(
          RawValuesInsertable({
            'title': Variable('Strategy'),
            'file_name': Variable('strategy.pdf'),
            'file_path': Variable('/data/app/strategy.pdf'),
            'file_hash': Variable('hash'),
            'file_size_bytes': Variable(1024),
          }),
        );
    await old.into(old.bookmarks).insert(
          RawValuesInsertable({
            'document_id': Variable(documentId),
            'page_number': Variable(12),
          }),
        );
    await old.into(old.notes).insert(
          RawValuesInsertable({
            'document_id': Variable(documentId),
            'page_number': Variable(47),
            'content': Variable('Worth citing'),
          }),
        );
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);

    expect(await db.select(db.bookmarks).get(), hasLength(1));
    expect((await db.select(db.notes).get()).single.content, 'Worth citing');

    await db.close();
  });
}
