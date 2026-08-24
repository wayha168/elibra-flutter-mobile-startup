import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Loads book content from API PDF/text endpoints, converts PDF → reader pages,
/// and caches results so reopening a book is fast.
class BookContentService {
  BookContentService._();
  static final BookContentService instance = BookContentService._();

  final _api = ApiClient.instance;
  final _memoryPages = <String, List<BookPage>>{};
  final _inflight = <String, Future<List<BookPage>>>{};

  /// Progressive first-batch size so the reader opens quickly.
  static const warmPages = 4;
  static const charsPerPage = 1100;
  /// Bump when extraction/layout changes so stale disk caches are ignored.
  static const cacheVersion = 'v4';

  Future<List<BookPage>> loadPages(
    Book book, {
    int? maxPages,
    bool trial = false,
    void Function(List<BookPage> pages)? onProgress,
  }) async {
    final limit = maxPages ?? (trial ? book.pages.clamp(1, 40) : null);
    final accountKey = _accountCacheKey;
    final cacheKey =
      '$cacheVersion|$accountKey|${book.id}|${limit ?? 'full'}|${trial ? 't' : 'f'}';

    final mem = _memoryPages[cacheKey];
    if (mem != null && mem.isNotEmpty) {
      onProgress?.call(mem);
      return mem;
    }

    final disk = await _readDiskCache(cacheKey);
    if (disk != null && disk.isNotEmpty) {
      _memoryPages[cacheKey] = disk;
      onProgress?.call(disk);
      return disk;
    }

    final existing = _inflight[cacheKey];
    if (existing != null) return existing;

    final future = _loadUncached(
      book,
      limit: limit,
      cacheKey: cacheKey,
      onProgress: onProgress,
    );
    _inflight[cacheKey] = future;
    try {
      return await future;
    } finally {
      _inflight.remove(cacheKey);
    }
  }

  Future<bool> hasOfflineCopy(Book book, {bool trial = false}) async {
    final limit = trial ? book.pages.clamp(1, 40) : null;
    final accountKey = _accountCacheKey;
    final cacheKey =
      '$cacheVersion|$accountKey|${book.id}|${limit ?? 'full'}|${trial ? 't' : 'f'}';
    final pages = await _readDiskCache(cacheKey);
    if (pages != null && pages.isNotEmpty) return true;
    final pdf = await _readPdfBytes(book.id);
    return pdf != null && _looksLikePdf(pdf);
  }

  Future<bool> cacheForOffline(Book book) async {
    final pages = await loadPages(book);
    return pages.isNotEmpty && await hasOfflineCopy(book);
  }

  String get _accountCacheKey {
    final accountId = AuthApi.instance.currentUser?.id.trim();
    if (accountId == null || accountId.isEmpty) return 'guest';
    return accountId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  /// Public helpers for unit tests / offline tooling.
  static List<BookPage> pagesFromPlainText(
    String text, {
    required String title,
    required String author,
    int? limit,
    int charsPerPage = charsPerPage,
  }) {
    return _paginatePlainText(
      text,
      title: title,
      author: author,
      limit: limit,
      charsPerPage: charsPerPage,
    );
  }

  /// Synchronously extract + paginate PDF bytes (no network).
  static List<BookPage> pagesFromPdfBytes(
    Uint8List bytes, {
    required String title,
    required String author,
    int? limit,
    int charsPerPage = charsPerPage,
  }) {
    return _extractPdfInIsolate(
      _PdfExtractArgs(
        bytes: bytes,
        title: title,
        author: author,
        limit: limit,
        charsPerPage: charsPerPage,
      ),
    );
  }

  static bool looksLikePdf(Uint8List bytes) => _looksLikePdf(bytes);

  Future<List<BookPage>> _loadUncached(
    Book book, {
    required String cacheKey,
    int? limit,
    void Function(List<BookPage> pages)? onProgress,
  }) async {
    // 1) Prefer real PDF bytes (cached file or download) so reader shows book data.
    final bytes = await _downloadPdfBytes(book);
    if (bytes != null && bytes.isNotEmpty && _looksLikePdf(bytes)) {
      await _writePdfBytes(book.id, bytes);

      final extracted = await _extractPdfPagesProgressive(
        bytes,
        title: book.title,
        author: book.author,
        limit: limit,
        onProgress: (partial) {
          _memoryPages[cacheKey] = partial;
          onProgress?.call(partial);
        },
      );

      if (extracted.isNotEmpty) {
        _memoryPages[cacheKey] = extracted;
        await _writeDiskCache(cacheKey, extracted);
        onProgress?.call(extracted);
        return extracted;
      }
    }

    // 2) Structured JSON / plain-text read payload (no PDF available).
    final jsonPages = await _tryFetchJsonPages(book, limit: limit);
    if (jsonPages != null && jsonPages.isNotEmpty) {
      _memoryPages[cacheKey] = jsonPages;
      await _writeDiskCache(cacheKey, jsonPages);
      onProgress?.call(jsonPages);
      return jsonPages;
    }

    // 3) Last resort sample — only when nothing readable was found.
    final fallback = book.readerPages(maxPages: limit);
    _memoryPages[cacheKey] = fallback;
    onProgress?.call(fallback);
    return fallback;
  }

  Future<List<BookPage>?> _tryFetchJsonPages(Book book, {int? limit}) async {
    final candidates = <String>[
      if (book.readUrl != null) book.readUrl!,
      ApiConstants.bookRead(book.id),
    ];

    for (final pathOrUrl in candidates) {
      try {
        final response = await _getFlexible(
          pathOrUrl,
          options: Options(
            responseType: ResponseType.json,
            receiveTimeout: const Duration(seconds: 45),
          ),
        );
        final pages = _pagesFromJsonBody(response.data, book: book, limit: limit);
        if (pages != null && pages.isNotEmpty) return pages;
      } on ApiException {
        continue;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Future<Uint8List?> _downloadPdfBytes(Book book) async {
    // Local PDF cache first.
    final cached = await _readPdfBytes(book.id);
    if (cached != null && _looksLikePdf(cached)) return cached;

    final candidates = <String>[
      if (book.downloadUrl != null) book.downloadUrl!,
      if (book.readUrl != null) book.readUrl!,
      if (book.previewUrl != null) book.previewUrl!,
      ApiConstants.bookDownload(book.id),
      ApiConstants.bookPdf(book.id),
      ApiConstants.bookRead(book.id),
    ];

    for (final pathOrUrl in candidates) {
      try {
        final response = await _getFlexible(
          pathOrUrl,
          options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: const Duration(seconds: 90),
            headers: const {'Accept': 'application/pdf,*/*'},
          ),
        );
        final data = response.data;
        Uint8List? bytes;
        if (data is Uint8List) {
          bytes = data;
        } else if (data is List<int>) {
          bytes = Uint8List.fromList(data);
        } else if (data is Map) {
          // Some APIs wrap a URL or base64 PDF.
          final nested = data['data'] is Map
              ? Map<String, dynamic>.from(data['data'] as Map)
              : Map<String, dynamic>.from(data);
          final url = nested['url']?.toString() ??
              nested['download_url']?.toString() ??
              nested['pdf_url']?.toString() ??
              nested['file_url']?.toString();
          final b64 = nested['content']?.toString() ??
              nested['pdf_base64']?.toString() ??
              nested['data']?.toString();
          if (url != null && url.isNotEmpty && url != 'null') {
            bytes = await _downloadAbsoluteOrRelative(url);
          } else if (b64 != null && b64.length > 64) {
            try {
              bytes = Uint8List.fromList(base64Decode(b64));
            } catch (_) {}
          }
        }

        if (bytes != null && _looksLikePdf(bytes)) return bytes;
      } on ApiException {
        continue;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Future<Response<dynamic>> _getFlexible(
    String pathOrUrl, {
    Options? options,
  }) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return _api.dio.get(pathOrUrl, options: options).then((r) {
        final status = r.statusCode ?? 0;
        if (status >= 400) {
          throw ApiException(
            message: 'Request failed ($status)',
            statusCode: status,
          );
        }
        return r;
      });
    }
    return _api.get(pathOrUrl, options: options);
  }

  Future<Uint8List?> _downloadAbsoluteOrRelative(String url) async {
    try {
      final response = await _getFlexible(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 90),
          headers: const {'Accept': 'application/pdf,*/*'},
        ),
      );
      final data = response.data;
      if (data is Uint8List) return data;
      if (data is List<int>) return Uint8List.fromList(data);
    } catch (_) {}
    return null;
  }

  Future<List<BookPage>> _extractPdfPagesProgressive(
    Uint8List bytes, {
    required String title,
    required String author,
    int? limit,
    void Function(List<BookPage> pages)? onProgress,
  }) async {
    // Heavy sync work off the UI isolate.
    final all = await compute(
      _extractPdfInIsolate,
      _PdfExtractArgs(
        bytes: bytes,
        title: title,
        author: author,
        limit: limit,
        charsPerPage: charsPerPage,
      ),
    );

    if (all.isEmpty) return const [];

    // Emit a warm subset first if the caller is listening.
    if (onProgress != null && all.length > warmPages) {
      onProgress(all.sublist(0, warmPages));
      // Yield so UI can paint before full list lands.
      await Future<void>.delayed(Duration.zero);
    }
    return all;
  }

  List<BookPage>? _pagesFromJsonBody(
    dynamic body, {
    required Book book,
    int? limit,
  }) {
    if (body == null) return null;

    Map<String, dynamic>? root;
    if (body is Map) {
      root = Map<String, dynamic>.from(body);
      if (root['data'] is Map) {
        root = Map<String, dynamic>.from(root['data'] as Map);
      }
    }

    if (root != null) {
      final pagesRaw = root['pages'] ?? root['chapters'] ?? root['content_pages'];
      if (pagesRaw is List && pagesRaw.isNotEmpty) {
        final pages = <BookPage>[];
        for (var i = 0; i < pagesRaw.length; i++) {
          if (limit != null && pages.length >= limit) break;
          final item = pagesRaw[i];
          if (item is Map) {
            final m = Map<String, dynamic>.from(item);
            final content = (m['content'] ?? m['text'] ?? m['body'] ?? '')
                .toString()
                .trim();
            if (content.isEmpty) continue;
            pages.add(
              BookPage(
                chapter: (m['chapter'] ?? m['title'] ?? 'Page ${i + 1}')
                    .toString(),
                content: content,
              ),
            );
          } else if (item is String && item.trim().isNotEmpty) {
            pages.add(BookPage(chapter: 'Page ${i + 1}', content: item.trim()));
          }
        }
        if (pages.isNotEmpty) return pages;
      }

      final text = (root['text'] ?? root['content'] ?? root['body'])
          ?.toString()
          .trim();
      if (text != null && text.isNotEmpty && !_looksLikePdfString(text)) {
        return _paginatePlainText(
          text,
          title: book.title,
          author: book.author,
          limit: limit,
        );
      }
    }

    if (body is String && body.trim().isNotEmpty && !_looksLikePdfString(body)) {
      return _paginatePlainText(
        body.trim(),
        title: book.title,
        author: book.author,
        limit: limit,
      );
    }
    return null;
  }

  static List<BookPage> _paginatePlainText(
    String text, {
    required String title,
    required String author,
    int? limit,
    int charsPerPage = charsPerPage,
  }) {
    final cleaned = _normalizePdfText(text);
    if (cleaned.isEmpty) return const [];

    final chunks = <String>[];
    var i = 0;
    while (i < cleaned.length) {
      var end = (i + charsPerPage).clamp(0, cleaned.length);
      if (end < cleaned.length) {
        final soft = cleaned.lastIndexOf(RegExp(r'[\s\n]'), end);
        if (soft > i + (charsPerPage ~/ 3)) end = soft;
      }
      chunks.add(cleaned.substring(i, end).trim());
      i = end;
      while (i < cleaned.length &&
          (cleaned.codeUnitAt(i) == 0x20 || cleaned.codeUnitAt(i) == 0x0A)) {
        i++;
      }
    }

    final count = limit == null
        ? chunks.length
        : chunks.length.clamp(0, limit.clamp(1, 500));
    return [
      for (var p = 0; p < count; p++)
        BookPage(
          chapter: 'Page ${p + 1}',
          content: p == 0
              ? '$title\n\nby $author\n\n${chunks[p]}'
              : chunks[p],
        ),
    ];
  }

  /// Turns Syncfusion's often word-broken extraction into readable paragraphs.
  static String _normalizePdfText(String raw) {
    var text = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    // Join hyphenated line-breaks: "exam-\nple" → "example"
    text = text.replaceAllMapped(
      RegExp(r'(\w)-\n(\w)'),
      (m) => '${m[1]}${m[2]}',
    );

    final lines = text.split('\n');
    final nonEmpty = [
      for (final line in lines)
        if (line.trim().isNotEmpty) line.trim(),
    ];
    if (nonEmpty.isEmpty) return '';

    final avgLen =
        nonEmpty.map((l) => l.length).reduce((a, b) => a + b) / nonEmpty.length;
    final shortRatio =
        nonEmpty.where((l) => l.length <= 24).length / nonEmpty.length;

    // Typical broken extraction: one token/word per line.
    if (avgLen < 28 || shortRatio > 0.55) {
      final buf = StringBuffer();
      for (final line in lines) {
        final t = line.trim();
        if (t.isEmpty) {
          if (!buf.toString().endsWith('\n\n')) buf.write('\n\n');
          continue;
        }
        final soFar = buf.toString();
        if (soFar.isNotEmpty && !soFar.endsWith('\n')) {
          // Keep punctuation tight; otherwise insert a space.
          final prev = soFar[soFar.length - 1];
          final needsSpace = !RegExp(r'[\(\[\{“"‘]').hasMatch(prev) &&
              !RegExp(r'^[\)\]\}\.,;:!?\u2019\u201D]').hasMatch(t);
          if (needsSpace) buf.write(' ');
        }
        buf.write(t);
      }
      text = buf.toString();
    } else {
      text = lines.map((l) => l.trimRight()).join('\n');
    }

    text = text
        .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
        .replaceAll(RegExp(r' *\n *'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return text;
  }

  /// Build clean page text from Syncfusion [TextLine]s (words joined with spaces).
  static String _textFromLines(List<TextLine> lines) {
    if (lines.isEmpty) return '';
    final buf = StringBuffer();
    double? prevBottom;
    for (final line in lines) {
      final words = line.wordCollection;
      if (words.isEmpty) continue;
      final lineText = [
        for (final w in words)
          if (w.text.trim().isNotEmpty) w.text.trim(),
      ].join(' ');
      if (lineText.isEmpty) continue;

      if (buf.isNotEmpty) {
        final gap = prevBottom == null
            ? 0.0
            : (line.bounds.top - prevBottom).abs();
        final lineHeight = line.bounds.height <= 0 ? 12.0 : line.bounds.height;
        // Large vertical gap → paragraph break; else soft newline.
        if (gap > lineHeight * 1.6) {
          buf.write('\n\n');
        } else {
          buf.write('\n');
        }
      }
      buf.write(lineText);
      prevBottom = line.bounds.bottom;
    }
    return _normalizePdfText(buf.toString());
  }

  /// Pull embedded JPEG/PNG streams from raw PDF bytes.
  static List<Uint8List> _extractEmbeddedImages(Uint8List pdf) {
    final out = <Uint8List>[];
    final seen = <int>{};

    void collect(int startMarker0, int startMarker1, List<int> endMarker) {
      var i = 0;
      while (i < pdf.length - 2) {
        if (pdf[i] == startMarker0 && pdf[i + 1] == startMarker1) {
          final start = i;
          var end = -1;
          for (var j = start + 2; j < pdf.length - endMarker.length; j++) {
            var match = true;
            for (var k = 0; k < endMarker.length; k++) {
              if (pdf[j + k] != endMarker[k]) {
                match = false;
                break;
              }
            }
            if (match) {
              end = j + endMarker.length;
              break;
            }
          }
          if (end > start) {
            final len = end - start;
            // Skip tiny icons / noise.
            if (len > 2500 && !seen.contains(start)) {
              seen.add(start);
              out.add(Uint8List.sublistView(pdf, start, end));
            }
            i = end;
            continue;
          }
        }
        i++;
      }
    }

    // JPEG SOI … EOI
    collect(0xFF, 0xD8, const [0xFF, 0xD9]);
    // PNG signature … IEND
    collect(0x89, 0x50, const [
      0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ]);

    // Prefer larger images first (illustrations over icons).
    out.sort((a, b) => b.length.compareTo(a.length));
    if (out.length > 40) return out.sublist(0, 40);
    return out;
  }

  static bool _looksLikePdf(Uint8List bytes) {
    if (bytes.length < 5) return false;
    return bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46; // %PDF
  }

  static bool _looksLikePdfString(String s) =>
      s.startsWith('%PDF') || s.startsWith('JVBERi0'); // base64 %PDF

  Future<Directory?> _cacheDir() async {
    if (kIsWeb) return null;
    try {
      final root = await getApplicationSupportDirectory();
        final accountId = AuthApi.instance.currentUser?.id.trim();
        final accountKey = accountId == null || accountId.isEmpty
          ? 'guest'
          : accountId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final dir = Directory('${root.path}/book_content/$accountKey');
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  Future<File?> _pagesCacheFile(String cacheKey) async {
    final dir = await _cacheDir();
    if (dir == null) return null;
    final safe = cacheKey.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return File('${dir.path}/pages_$safe.json');
  }

  Future<File?> _pdfCacheFile(String bookId) async {
    final dir = await _cacheDir();
    if (dir == null) return null;
    final safe = bookId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return File('${dir.path}/pdf_$safe.pdf');
  }

  Future<List<BookPage>?> _readDiskCache(String cacheKey) async {
    try {
      final file = await _pagesCacheFile(cacheKey);
      if (file == null || !await file.exists()) return null;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return [
        for (final item in decoded)
          if (item is Map)
            BookPage(
              chapter: item['chapter']?.toString() ?? 'Page',
              content: item['content']?.toString() ?? '',
              imageBytes: [
                for (final img in (item['images'] is List
                    ? item['images'] as List
                    : const []))
                  if (img is String && img.isNotEmpty)
                    Uint8List.fromList(base64Decode(img)),
              ],
            ),
      ].where((p) => p.content.trim().isNotEmpty || p.hasImages).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeDiskCache(String cacheKey, List<BookPage> pages) async {
    try {
      final file = await _pagesCacheFile(cacheKey);
      if (file == null) return;
      final payload = [
        for (final p in pages)
          {
            'chapter': p.chapter,
            'content': p.content,
            if (p.imageBytes.isNotEmpty)
              'images': [
                for (final img in p.imageBytes) base64Encode(img),
              ],
          },
      ];
      await file.writeAsString(jsonEncode(payload), flush: true);
    } catch (_) {}
  }

  Future<Uint8List?> _readPdfBytes(String bookId) async {
    try {
      final file = await _pdfCacheFile(bookId);
      if (file == null || !await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writePdfBytes(String bookId, Uint8List bytes) async {
    try {
      final file = await _pdfCacheFile(bookId);
      if (file == null) return;
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {}
  }
}

class _PdfExtractArgs {
  const _PdfExtractArgs({
    required this.bytes,
    required this.title,
    required this.author,
    required this.charsPerPage,
    this.limit,
  });

  final Uint8List bytes;
  final String title;
  final String author;
  final int charsPerPage;
  final int? limit;
}

/// Runs inside [compute] isolate — must be a top-level/static function.
List<BookPage> _extractPdfInIsolate(_PdfExtractArgs args) {
  PdfDocument? document;
  try {
    document = PdfDocument(inputBytes: args.bytes);
    final pageCount = document.pages.count;
    if (pageCount <= 0) return const [];

    final maxPdfPages = args.limit == null
        ? pageCount
        : pageCount.clamp(1, args.limit!);

    final extractor = PdfTextExtractor(document);
    final embedded = BookContentService._extractEmbeddedImages(args.bytes);
    final pages = <BookPage>[];

    for (var i = 0; i < maxPdfPages; i++) {
      List<TextLine> lines;
      try {
        lines = extractor.extractTextLines(
          startPageIndex: i,
          endPageIndex: i,
        );
      } catch (_) {
        lines = const [];
      }

      var text = BookContentService._textFromLines(lines);
      if (text.isEmpty) {
        // Fallback if line extraction fails for this page.
        try {
          text = BookContentService._normalizePdfText(
            extractor
                .extractText(
                  startPageIndex: i,
                  endPageIndex: i,
                  layoutText: true,
                )
                .trim(),
          );
        } catch (_) {
          text = '';
        }
      }

      final images = <Uint8List>[];
      if (i < embedded.length) {
        images.add(embedded[i]);
      }
      // Also attach leftover images onto early pages if few pages / many images.
      if (i == 0 && embedded.length > maxPdfPages) {
        for (var j = maxPdfPages; j < embedded.length && j < maxPdfPages + 3; j++) {
          images.add(embedded[j]);
        }
      }

      if (text.isEmpty && images.isEmpty) continue;

      final content = i == 0 && text.isNotEmpty
          ? '${args.title}\n\nby ${args.author}\n\n$text'
          : text;

      pages.add(
        BookPage(
          chapter: 'Page ${i + 1}',
          content: content,
          imageBytes: images,
        ),
      );
    }

    // If line-based extraction produced almost nothing, fall back to full-text
    // reflow pagination (still cleaned).
    final joinedLen =
        pages.fold<int>(0, (sum, p) => sum + p.content.trim().length);
    if (pages.isEmpty || joinedLen < 40) {
      final buffer = StringBuffer();
      for (var i = 0; i < maxPdfPages; i++) {
        try {
          final pageText = extractor.extractText(
            startPageIndex: i,
            endPageIndex: i,
            layoutText: true,
          );
          if (pageText.trim().isEmpty) continue;
          if (buffer.isNotEmpty) buffer.write('\n\n');
          buffer.write(pageText);
        } catch (_) {}
      }
      final full = BookContentService._normalizePdfText(buffer.toString());
      if (full.isEmpty) return pages;
      final fallback = BookContentService._paginatePlainText(
        full,
        title: args.title,
        author: args.author,
        limit: args.limit,
        charsPerPage: args.charsPerPage,
      );
      if (fallback.isEmpty) return pages;
      // Attach images onto fallback pages.
      return [
        for (var i = 0; i < fallback.length; i++)
          BookPage(
            chapter: fallback[i].chapter,
            content: fallback[i].content,
            imageBytes: i < embedded.length ? [embedded[i]] : const [],
          ),
      ];
    }

    return pages;
  } catch (_) {
    return const [];
  } finally {
    document?.dispose();
  }
}
