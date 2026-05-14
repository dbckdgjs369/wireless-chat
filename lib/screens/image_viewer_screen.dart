import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ImageViewerScreen extends StatefulWidget {
  final String hostIP;
  final int port;
  final String imageId;
  final String filename;
  final int? size;

  const ImageViewerScreen({
    super.key,
    required this.hostIP,
    required this.port,
    required this.imageId,
    required this.filename,
    this.size,
  });

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  bool _downloading = false;

  String get _imageUrl =>
      'http://${widget.hostIP}:${widget.port}/image/${widget.imageId}';

  Future<void> _downloadAndShare() async {
    setState(() => _downloading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final response = await http.get(Uri.parse(_imageUrl));
      if (response.statusCode != 200) {
        throw StateError('HTTP ${response.statusCode}');
      }
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/${widget.filename}');
      await file.writeAsBytes(response.bodyBytes);

      // ignore: deprecated_member_use
      await Share.shareXFiles(
        [XFile(file.path, name: widget.filename)],
        text: widget.filename,
      );

      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('저장 시트가 열렸습니다 — "이미지 저장" 선택'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('다운로드 실패: $e')),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sizeText = widget.size == null
        ? ''
        : widget.size! >= 1024 * 1024
            ? ' · ${(widget.size! / 1024 / 1024).toStringAsFixed(1)} MB'
            : ' · ${(widget.size! / 1024).toStringAsFixed(0)} KB';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          '${widget.filename}$sizeText',
          style: const TextStyle(fontSize: 14),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: Image.network(
                  _imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    final p = progress.expectedTotalBytes != null
                        ? progress.cumulativeBytesLoaded /
                            progress.expectedTotalBytes!
                        : null;
                    return Center(
                      child: CircularProgressIndicator(
                        value: p,
                        color: Colors.white,
                      ),
                    );
                  },
                  errorBuilder: (_, _, _) => const Center(
                    child: Text(
                      '원본을 가져올 수 없습니다\n(호스트 연결 확인)',
                      style: TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _downloading ? null : _downloadAndShare,
                  icon: _downloading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.download),
                  label: Text(_downloading ? '받는 중...' : '내 갤러리에 저장'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
