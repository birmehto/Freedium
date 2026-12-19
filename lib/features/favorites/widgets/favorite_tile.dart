import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/article_meta.dart';
import '../../../core/models/favorite_article.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';

/// A saved article row: a left thumbnail (the cover, or the app icon when a
/// story has none) beside a serif title and a
/// single quiet metadata line.
///
/// Deliberately plain — the list supplies the hairline separators and the
/// [Dismissible] supplies the swipe, so a tile is just the content and a
/// trailing delete control.
class FavoriteTile extends StatelessWidget {
  const FavoriteTile({
    required this.item,
    required this.onTap,
    required this.onDelete,
    this.imageUrl,
    this.hasOfflineCopy = false,
    super.key,
  });

  final FavoriteArticle item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  /// Optional override thumbnail (e.g. extracted from an older offline copy).
  final String? imageUrl;
  final bool hasOfflineCopy;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.ink(context);
    final muted = AppTheme.muted(context);
    final rule = AppTheme.rule(context);
    final resolvedImageUrl = ArticleMeta.cleanImageUrl(
      imageUrl ?? item.imageUrl,
    );

    return InkResponse(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            _ArticleThumbnail(
              url: resolvedImageUrl,
              rule: rule,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title.trim().isEmpty ? 'Untitled Article' : item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.sourceSerif4(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: ink,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _meta(item),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: muted),
                        ),
                      ),
                      if (hasOfflineCopy) ...[
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Available offline',
                          child: Icon(
                            LucideIcons.check,
                            size: 12,
                            color: muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton(
              icon: Icon(LucideIcons.trash2, size: 18, color: muted),
              tooltip: 'Remove from library',
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }

  /// Built once: constructing a `DateFormat` is locale-aware work, and a tile
  /// rebuilds on every scroll frame.
  static final DateFormat _dateFormat = DateFormat.yMMMd();

  static String _meta(FavoriteArticle item) => <String?>[
    item.author,
    item.domain,
    _dateFormat.format(item.visitedAt),
  ].whereType<String>().join(' · ');
}

class _ArticleThumbnail extends StatelessWidget {
  const _ArticleThumbnail({required this.url, required this.rule});

  static const double _size = 64;

  /// The story cover, or `null` when the article carried no image.
  final String? url;
  final Color rule;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheSize = (_size * dpr).round();
    final cover = url;

    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: rule, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      // No cover, or one that failed to load, falls back to the app's brand
      // mark rather than an empty broken-image glyph.
      child: cover == null
          ? const _BrandMark()
          : Image.network(
              cover,
              fit: BoxFit.cover,
              // Preserve aspect ratio while capping decoded height for smooth scroll.
              cacheHeight: cacheSize,
              gaplessPlayback: true,
              loadingBuilder: (context, child, loadingProgress) =>
                  loadingProgress == null ? child : const _BrandMark(),
              errorBuilder: (context, error, stackTrace) => const _BrandMark(),
            ),
    );
  }
}

/// The Freedium app icon, shown in place of a missing or failed cover.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/images/app_icon.png', fit: BoxFit.cover);
}
