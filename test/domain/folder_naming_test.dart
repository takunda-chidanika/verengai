import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/domain/services/folder_naming.dart';

String? ok(NameCheck check) => check is NameOk ? check.value : null;
bool changed(NameCheck check) => check is NameOk && check.changed;

void main() {
  group('folder names', () {
    test('an ordinary name passes through untouched', () {
      final check = sanitiseFolderName('Research Methods');
      expect(ok(check), 'Research Methods');
      expect(changed(check), isFalse);
    });

    test('strips characters a filesystem rejects', () {
      // A slash is the sharp one: left alone it turns a folder name into a path.
      expect(ok(sanitiseFolderName('Business/Strategy')), 'Business Strategy');
      expect(ok(sanitiseFolderName('Notes: draft?')), 'Notes draft');
      expect(ok(sanitiseFolderName(r'a\b*c"d<e>f|g')), 'a b c d e f g');
    });

    test('refuses a traversal outright', () {
      expect(sanitiseFolderName('..'), isA<NameRejected>());
      expect(sanitiseFolderName('.'), isA<NameRejected>());
    });

    test('strips a leading dot, which would hide the folder', () {
      expect(ok(sanitiseFolderName('.hidden')), 'hidden');
    });

    test('strips trailing dots and spaces, which collide once written', () {
      // FAT trims both, so "Papers " and "Papers" become one directory on disk while the database
      // still thinks there are two.
      expect(ok(sanitiseFolderName('Papers ')), 'Papers');
      expect(ok(sanitiseFolderName('Papers...')), 'Papers');
    });

    test('sidesteps Windows reserved names', () {
      // People sync their storage to a PC; a folder called CON breaks that sync silently.
      expect(ok(sanitiseFolderName('CON')), 'CON_');
      expect(ok(sanitiseFolderName('com1')), 'com1_');
      expect(ok(sanitiseFolderName('Contents')), 'Contents');
    });

    test('collapses whitespace and trims', () {
      expect(ok(sanitiseFolderName('  Strategy    and   Innovation  ')),
          'Strategy and Innovation');
    });

    test('rejects a name that is nothing but illegal characters', () {
      expect(sanitiseFolderName('///'), isA<NameRejected>());
      expect(sanitiseFolderName('   '), isA<NameRejected>());
    });

    test('caps the length', () {
      final check = sanitiseFolderName('x' * 200);
      expect(ok(check)!.length, 100);
      expect(changed(check), isTrue);
    });

    test('reports when it had to change something', () {
      expect(changed(sanitiseFolderName('Papers')), isFalse);
      expect(changed(sanitiseFolderName('Papers/')), isTrue);
    });
  });

  group('file names', () {
    test('keeps the extension', () {
      expect(ok(sanitiseFileName('Porter: Strategy.pdf')), 'Porter Strategy.pdf');
    });

    test('truncating a long title does not cost the extension', () {
      final check = sanitiseFileName('${'x' * 200}.pdf');
      expect(ok(check), endsWith('.pdf'));
    });

    test('a name with no extension is handled', () {
      expect(ok(sanitiseFileName('Notes')), 'Notes');
    });
  });

  group('collisions', () {
    test('an untaken name is left alone', () {
      expect(withoutCollision('Papers', {'Books'}), 'Papers');
    });

    test('numbers a taken name', () {
      expect(withoutCollision('Papers', {'Papers'}), 'Papers (2)');
      expect(withoutCollision('Papers', {'Papers', 'Papers (2)'}), 'Papers (3)');
    });

    test('treats case-only differences as taken', () {
      // On an SD card these are the same directory.
      expect(withoutCollision('Papers', {'papers'}), 'Papers (2)');
    });

    test('numbers before the extension, not after', () {
      expect(withoutCollision('Porter.pdf', {'Porter.pdf'}), 'Porter (2).pdf');
    });
  });
}
