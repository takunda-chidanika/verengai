/// Makes a name safe to use as a real directory or file.
///
/// The database will accept almost anything; a filesystem will not. Folders are now real
/// directories on shared storage, which on an SD card means FAT32 or exFAT, and that brings a
/// narrower set of rules than SQLite's "any text at all".
///
/// Every name goes through this at the repository boundary rather than in a dialog, so the import
/// path and the folder scan are held to the same rules as the UI.
library;

/// The outcome of checking a name.
sealed class NameCheck {
  const NameCheck();
}

/// The name is usable. [changed] is true when it had to be altered to get there, so the caller can
/// say "Saved as ..." instead of pretending nothing happened.
class NameOk extends NameCheck {
  const NameOk(this.value, {this.changed = false});

  final String value;
  final bool changed;
}

/// The name cannot be used at all, with a reason fit to show someone.
class NameRejected extends NameCheck {
  const NameRejected(this.reason);

  final String reason;
}

/// Characters no FAT or exFAT volume will accept in a name. A slash would also be a path
/// separator, which is how a folder name becomes a directory traversal.
final _illegal = RegExp(r'[/\\:*?"<>|\x00-\x1F]');

final _whitespaceRun = RegExp(r'\s+');

/// Reserved on Windows, which matters because people sync their storage to a PC. A folder called
/// `CON` breaks that sync in a way nobody ever manages to diagnose.
const _reserved = <String>{
  'con', 'prn', 'aux', 'nul',
  'com1', 'com2', 'com3', 'com4', 'com5', 'com6', 'com7', 'com8', 'com9',
  'lpt1', 'lpt2', 'lpt3', 'lpt4', 'lpt5', 'lpt6', 'lpt7', 'lpt8', 'lpt9',
};

/// Matches the existing column constraint.
const _maxLength = 100;

/// Cleans a folder name, or explains why it cannot be one.
NameCheck sanitiseFolderName(String input) {
  var name = input.replaceAll(_illegal, ' ').replaceAll(_whitespaceRun, ' ').trim();

  // A leading dot hides the directory from every file manager, which for a folder the user is
  // meant to see is a silent failure rather than a preference.
  while (name.startsWith('.')) {
    name = name.substring(1).trimLeft();
  }

  // Windows and Android's FAT driver both trim these, so "Papers " and "Papers" would become the
  // same directory while the database believed they were two.
  name = name.replaceAll(RegExp(r'[. ]+$'), '');

  if (name.isEmpty) {
    return const NameRejected('That name cannot be used for a folder.');
  }
  if (name == '.' || name == '..') {
    return const NameRejected('That name cannot be used for a folder.');
  }

  if (_reserved.contains(name.toLowerCase()) ||
      _reserved.contains(name.split('.').first.toLowerCase())) {
    name = '${name}_';
  }

  if (name.length > _maxLength) {
    name = name.substring(0, _maxLength).trimRight();
  }

  return NameOk(name, changed: name != input);
}

/// Cleans a file name, keeping its extension intact.
///
/// The extension is preserved separately so truncating a long title cannot leave a file that no
/// longer ends in `.pdf`.
NameCheck sanitiseFileName(String input) {
  final dot = input.lastIndexOf('.');
  final hasExtension = dot > 0 && dot > input.length - 8;
  final stem = hasExtension ? input.substring(0, dot) : input;
  final extension = hasExtension ? input.substring(dot) : '';

  final checked = sanitiseFolderName(stem);
  return switch (checked) {
    NameRejected() => checked,
    NameOk(:final value) => NameOk(
        '$value$extension',
        changed: '$value$extension' != input,
      ),
  };
}

/// Appends " (2)", " (3)" and so on until the name is not taken.
///
/// [taken] is compared without regard to case, because shared storage may be on an SD card where
/// `Papers` and `papers` are the same directory.
String withoutCollision(String name, Set<String> taken) {
  final lower = taken.map((e) => e.toLowerCase()).toSet();
  if (!lower.contains(name.toLowerCase())) return name;

  final dot = name.lastIndexOf('.');
  final hasExtension = dot > 0 && dot > name.length - 8;
  final stem = hasExtension ? name.substring(0, dot) : name;
  final extension = hasExtension ? name.substring(dot) : '';

  for (var n = 2; n < 1000; n++) {
    final candidate = '$stem ($n)$extension';
    if (!lower.contains(candidate.toLowerCase())) return candidate;
  }
  return '$stem ${DateTime.now().millisecondsSinceEpoch}$extension';
}
