import 'package:flutter/material.dart';

import 'package:verengai/core/utils/date_format.dart';
import 'package:verengai/core/widgets/progress_ring.dart';
import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/domain/models/document_x.dart';
import 'package:verengai/domain/models/enums.dart';

/// One document in the library list.
///
/// Leads with progress rather than a thumbnail: the question this screen answers is "where was I
/// with this?", and rendering a cover for every row would mean opening every PDF to draw the list.
class DocumentListTile extends StatelessWidget {
  const DocumentListTile({
    super.key,
    required this.document,
    required this.onTap,
    this.onLongPress,
  });

  final Document document;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final opened = document.lastOpenedAt;

    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      leading: document.status == DocumentStatus.unread
          ? Icon(Icons.picture_as_pdf_outlined,
              size: 34, color: theme.colorScheme.onSurfaceVariant)
          : ProgressRing(progress: document.progress),
      title: Text(
        document.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyLarge,
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          [
            if (document.status == DocumentStatus.unread)
              'Not started'
            else
              document.pageSentence,
            if (opened != null) DateFormatting.relativeDay(opened),
          ].join('  ·  '),
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
      trailing: document.isFavourite
          ? Icon(Icons.star, size: 20, color: theme.colorScheme.primary)
          : null,
    );
  }
}
