import 'package:flutter/material.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/domain/models/document_x.dart';
import 'package:verengai/domain/models/enums.dart';

/// One document in the library grid.
///
/// Stands in for a cover with a large page glyph and the title. Rendering real first pages would
/// mean opening every PDF in the library to draw one screen, which is exactly the sort of cost the
/// BRD's performance requirements rule out.
class DocumentGridTile extends StatelessWidget {
  const DocumentGridTile({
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
    final started = document.status != DocumentStatus.unread;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: theme.colorScheme.surfaceContainerHigh,
                    child: Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 44,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (document.isFavourite)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Icon(Icons.star, size: 18, color: theme.colorScheme.primary),
                    ),
                  if (started)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: LinearProgressIndicator(
                        value: document.progress,
                        minHeight: 4,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    started ? '${document.progressPercent}%' : 'Not started',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: started
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
