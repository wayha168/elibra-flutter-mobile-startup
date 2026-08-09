import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/api/images_api.dart';
import 'package:elibra_app/data/models/models.dart';

/// Cover from book `image_id` → `/v1/images/{id}` → `url`.
class BookCover extends StatefulWidget {
  const BookCover({
    super.key,
    required this.book,
    required this.width,
    required this.height,
    this.borderRadius,
    this.iconSize = 36,
  });

  final Book book;
  final double width;
  final double height;
  final BorderRadius? borderRadius;
  final double iconSize;

  @override
  State<BookCover> createState() => _BookCoverState();
}

class _BookCoverState extends State<BookCover> {
  String? _url;
  bool _loading = false;
  String? _resolvedForId;

  @override
  void initState() {
    super.initState();
    ImagesApi.instance.addListener(_onImagesChanged);
    _resolve();
  }

  /// Prefer absolute cover_url, then re-resolve when image_id changes.
  @override
  void didUpdateWidget(covariant BookCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.book.imageId != widget.book.imageId ||
        oldWidget.book.coverUrl != widget.book.coverUrl) {
      _url = null;
      _resolvedForId = null;
      _resolve();
    }
  }

  @override
  void dispose() {
    ImagesApi.instance.removeListener(_onImagesChanged);
    super.dispose();
  }

  void _onImagesChanged() {
    final id = widget.book.imageId;
    final cached = ImagesApi.instance.urlFor(id);
    if (cached != null && cached != _url && mounted) {
      setState(() {
        _url = cached;
        _resolvedForId = id;
        _loading = false;
      });
    }
  }

  Future<void> _resolve() async {
    // Prefer an absolute cover URL from the API when present.
    final direct = widget.book.coverUrl?.trim();
    if (direct != null &&
        direct.isNotEmpty &&
        (direct.startsWith('http://') || direct.startsWith('https://'))) {
      if (!mounted) return;
      setState(() {
        _url = direct;
        _resolvedForId = widget.book.imageId ?? direct;
        _loading = false;
      });
      return;
    }

    final imageId = widget.book.imageId;
    if (imageId == null || imageId.isEmpty) return;

    final cached = ImagesApi.instance.urlFor(imageId);
    if (cached != null) {
      if (!mounted) return;
      setState(() {
        _url = cached;
        _resolvedForId = imageId;
        _loading = false;
      });
      return;
    }

    if (_loading && _resolvedForId == imageId) return;
    setState(() => _loading = true);

    final url = await ImagesApi.instance.resolveUrl(imageId);
    if (!mounted) return;
    setState(() {
      _url = url;
      _resolvedForId = imageId;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = widget.borderRadius ?? BorderRadius.circular(16);
    final tones = [
      [p.brand100, p.brand200],
      [p.brand200, p.brand100],
      [p.brand50, p.brand100],
      [Color.lerp(p.brand400, p.brand50, 0.75)!, p.brand100],
      [Color.lerp(p.brand500, Colors.white, 0.8)!, p.brand200],
    ];
    final tone = tones[widget.book.tone % tones.length];

    Widget fallback({Widget? child}) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: tone,
          ),
        ),
        alignment: Alignment.center,
        child: child ??
            Icon(
              Icons.menu_book_rounded,
              size: widget.iconSize,
              color: p.brand600,
            ),
      );
    }

    final direct = widget.book.coverUrl?.trim();
    final imageId = widget.book.imageId;
    final url = _url ??
        (direct != null &&
                direct.isNotEmpty &&
                (direct.startsWith('http://') || direct.startsWith('https://'))
            ? direct
            : null) ??
        ImagesApi.instance.urlFor(imageId);

    if (url != null && url.isNotEmpty) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.network(
          url,
          width: widget.width,
          height: widget.height,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => fallback(
            child: Icon(
              Icons.broken_image_outlined,
              size: widget.iconSize * 0.75,
              color: p.brand600,
            ),
          ),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return fallback(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.brand600,
                  value: progress.expectedTotalBytes != null
                      ? progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!
                      : null,
                ),
              ),
            );
          },
        ),
      );
    }

    if (imageId == null || imageId.isEmpty) return fallback();

    if (_loading) {
      return fallback(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: p.brand600,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: _resolve,
      child: fallback(),
    );
  }
}
