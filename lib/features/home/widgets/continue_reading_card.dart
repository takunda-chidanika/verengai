import 'package:flutter/material.dart';

import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/domain/models/document_x.dart';

/// A card on the Continue Reading rail.
///
/// Shows the same three facts BRD section 9 puts on the home screen - title, position, percentage -
/// because the whole point of the rail is to answer "where was I?" without opening anything.
class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({super.key, required this.document, required this.onTap});

  final Document document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 210,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    document.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  document.pageSentence,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: document.progress,
                    minHeight: 5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${document.progressPercent}%',
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
