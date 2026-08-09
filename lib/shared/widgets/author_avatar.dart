import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/api/images_api.dart';
import 'package:elibra_app/data/models/models.dart';

/// Circular author photo from `image_url` / `image_id`, with initial fallback.
class AuthorAvatar extends StatefulWidget {
  const AuthorAvatar({
    super.key,
    required this.author,
    this.size = 64,
    this.borderWidth = 2,
  });

  final Author author;
  final double size;
  final double borderWidth;

  @override
  State<AuthorAvatar> createState() => _AuthorAvatarState();
}

class _AuthorAvatarState extends State<AuthorAvatar> {
  String? _url;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ImagesApi.instance.addListener(_onImagesChanged);
    _resolve();
  }

  @override
  void didUpdateWidget(covariant AuthorAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.author.id != widget.author.id ||
        oldWidget.author.imageId != widget.author.imageId ||
        oldWidget.author.imageUrl != widget.author.imageUrl) {
      _url = null;
      _failed = false;
      _resolve();
    }
  }

  @override
  void dispose() {
    ImagesApi.instance.removeListener(_onImagesChanged);
    super.dispose();
  }

  void _onImagesChanged() {
    final id = widget.author.imageId;
    final cached = ImagesApi.instance.urlFor(id);
    if (cached != null && cached != _url && mounted) {
      setState(() {
        _url = cached;
        _failed = false;
      });
    }
  }

  Future<void> _resolve() async {
    final direct = widget.author.resolvedImageUrl;
    if (direct != null && direct.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        _url = direct;
        _failed = false;
      });
      return;
    }

    final id = widget.author.imageId;
    if (id == null || id.isEmpty) return;

    final cached = ImagesApi.instance.urlFor(id);
    if (cached != null) {
      if (!mounted) return;
      setState(() {
        _url = cached;
        _failed = false;
      });
      return;
    }

    final url = await ImagesApi.instance.resolveUrl(id);
    if (!mounted) return;
    setState(() {
      _url = url;
      _failed = url == null || url.isEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final initial =
        widget.author.name.isNotEmpty ? widget.author.name[0].toUpperCase() : 'A';
    final showImage = _url != null && _url!.isNotEmpty && !_failed;

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: p.brand200.withValues(alpha: 0.9),
          width: widget.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: p.glow.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: showImage
            ? Image.network(
                _url!,
                fit: BoxFit.cover,
                width: widget.size,
                height: widget.size,
                errorBuilder: (_, __, ___) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && !_failed) setState(() => _failed = true);
                  });
                  return _InitialFallback(initial: initial, size: widget.size);
                },
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return ColoredBox(
                    color: p.brand100,
                    child: Center(
                      child: SizedBox(
                        width: widget.size * 0.28,
                        height: widget.size * 0.28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.brand600,
                        ),
                      ),
                    ),
                  );
                },
              )
            : _InitialFallback(initial: initial, size: widget.size),
      ),
    );
  }
}

class _InitialFallback extends StatelessWidget {
  const _InitialFallback({required this.initial, required this.size});

  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.brand400, p.brand700],
        ),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
