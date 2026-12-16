import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/book_repository.dart';
import '../theme/app_tokens.dart';
import 'auto_direction_text.dart';

/// What a cover without photo shows, depending on its size.
enum CoverSize { large, medium, small }

/// Photo of a book, or its title on a plain cover when it has none.
class BookCover extends ConsumerWidget {
  const BookCover({
    super.key,
    required this.title,
    this.author = '',
    this.coverUrl,
    this.photo,
    this.size = CoverSize.large,
  });

  final String title;
  final String author;

  /// `Book.coverUrl`.
  final String? coverUrl;

  /// Photo not sent yet. It replaces [coverUrl].
  final Uint8List? photo;
  final CoverSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plain = _PlainCover(title: title, author: author, size: size);
    final ImageProvider<Object>? image = switch ((photo, coverUrl)) {
      (final photo?, _) => MemoryImage(photo),
      (_, final url?) => CoverImage(
        url,
        ref.read(bookRepositoryProvider).getCover,
      ),
      _ => null,
    };
    // The title is always written next to the cover.
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.cover),
          child: image == null
              ? plain
              : LayoutBuilder(
                  builder: (context, constraints) => Image(
                    // Decoded at the size of the screen, to save memory.
                    image: ResizeImage(
                      image,
                      width:
                          (constraints.maxWidth *
                                  MediaQuery.devicePixelRatioOf(context))
                              .ceil(),
                      policy: ResizeImagePolicy.exact,
                    ),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    frameBuilder: (_, child, frame, isSynchronous) =>
                        frame == null && !isSynchronous
                        ? const ColoredBox(
                            color: AppColors.bgSurface,
                            child: SizedBox.expand(),
                          )
                        : child,
                    errorBuilder: (_, _, _) => plain,
                  ),
                ),
        ),
      ),
    );
  }
}

class _PlainCover extends StatelessWidget {
  const _PlainCover({
    required this.title,
    required this.author,
    required this.size,
  });

  final String title;
  final String author;
  final CoverSize size;

  @override
  Widget build(BuildContext context) {
    const heading = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 18,
      height: 22 / 18,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
    final small = AppTextStyles.label.copyWith(
      height: 18 / 14,
      color: AppColors.textPrimary,
    );
    // It replaces a photo, so its text does not follow the text size.
    return MediaQuery.withNoTextScaling(
      child: ColoredBox(
        color: AppColors.bgSelected,
        child: switch (size) {
          CoverSize.small => Center(
            child: Text(
              title.trim().characters.take(1).toUpperCase().toString(),
              style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
            ),
          ),
          CoverSize.medium => Padding(
            padding: const EdgeInsets.all(AppSpacing.icon),
            child: AutoDirectionText(
              title,
              style: small.copyWith(fontWeight: FontWeight.w600),
              maxLines: 6,
            ),
          ),
          CoverSize.large => Padding(
            padding: const EdgeInsets.all(AppSpacing.list),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AutoDirectionText(title, style: heading, maxLines: 6),
                AutoDirectionText(author, style: small, maxLines: 2),
              ],
            ),
          ),
        },
      ),
    );
  }
}

/// Photo read with the API client, because its address needs the token.
/// Flutter keeps the last images in memory, under their address.
@immutable
class CoverImage extends ImageProvider<CoverImage> {
  const CoverImage(this.url, this._load);

  final String url;
  final Future<Uint8List> Function(String url) _load;

  @override
  Future<CoverImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(CoverImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _decode(key, decode),
        scale: 1,
        debugLabel: url,
      );

  Future<ui.Codec> _decode(CoverImage key, ImageDecoderCallback decode) async {
    try {
      final bytes = await _load(url);
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      // A failed photo is asked again the next time it is shown.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is CoverImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
