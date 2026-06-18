import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/watch_face_provider.dart';
import '../models/user_watch_face.dart';
import '../services/export_service.dart';
import 'editor_screen.dart';

class UserDetailScreen extends StatefulWidget {
  final String watchFaceId;
  const UserDetailScreen({super.key, required this.watchFaceId});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  bool _isDownloading = false;
  bool _downloadComplete = false;
  bool _isExporting = false;
  final GlobalKey _previewRepaintKey = GlobalKey();

  Color _parseColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return Colors.white;
    }
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'AMOLED': return const Color(0xFF2979FF);
      case 'Gaming': return const Color(0xFF00C853);
      case 'Minimal': return const Color(0xFF9C27B0);
      case 'Anime': return const Color(0xFFFF4081);
      default: return const Color(0xFF2979FF);
    }
  }

  Future<void> _openEditor(UserWatchFace face) async {
    final result = await Navigator.push<List<WidgetLayer>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          backgroundImagePath: face.localImagePath ?? face.networkImageUrl,
          initialLayers: face.layers,
        ),
      ),
    );
    if (result != null && mounted) {
      face.layers = result;
      final provider = context.read<WatchFaceProvider>();
      await provider.saveUserWatchFace(face);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text('Watch face updated!'),
          ]),
          backgroundColor: const Color(0xFF00C853),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  Future<void> _delete(BuildContext context, UserWatchFace face) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Watch Face',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to delete "${face.title}"? This cannot be undone.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF4081),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      final prov = context.read<WatchFaceProvider>();
      await prov.deleteUserWatchFace(face.id);
      if (mounted) Navigator.pop(context);
    }
  }

  // ─── Export & Share ──────────────────────────────────────────────────────────
  Future<void> _exportShare(UserWatchFace face) async {
    setState(() => _isExporting = true);
    await Future.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;

    final result = await ExportService().exportAndShare(
      _previewRepaintKey,
      face.title,
    );

    if (!mounted) return;
    setState(() => _isExporting = false);

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(
          result.success ? Icons.check_circle_rounded : Icons.error_rounded,
          color: Colors.white,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            result.success
                ? (kIsWeb
                    ? 'Watch face exported!'
                    : result.savedPath != null
                        ? 'Saved & shared!\n${result.savedPath!.split('/').last}'
                        : 'Shared successfully!')
                : 'Export failed: ${result.error}',
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ]),
      backgroundColor:
          result.success ? const Color(0xFF00C853) : const Color(0xFFFF4081),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 4),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WatchFaceProvider>();
    final face = provider.getUserFaceById(widget.watchFaceId);

    if (face == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0A0F),
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: const Center(
            child: Text('Not found', style: TextStyle(color: Colors.white))),
      );
    }

    final imgPath = face.localImagePath ?? face.networkImageUrl ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: CustomScrollView(
        slivers: [
          // Hero SliverAppBar
          SliverAppBar(
            expandedHeight: 340,
            pinned: true,
            backgroundColor: const Color(0xFF0A0A0F),
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: Container(
                decoration:
                    BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_rounded,
                      color: Colors.white, size: 18),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              // Edit button
              Padding(
                padding: const EdgeInsets.all(8),
                child: Container(
                  decoration: BoxDecoration(
                      color: Colors.black54, shape: BoxShape.circle),
                  child: IconButton(
                    icon: const Icon(Icons.edit_rounded,
                        color: Color(0xFF2979FF), size: 20),
                    onPressed: () => _openEditor(face),
                  ),
                ),
              ),
              // Delete button
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                child: Container(
                  decoration: BoxDecoration(
                      color: Colors.black54, shape: BoxShape.circle),
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Color(0xFFFF4081), size: 20),
                    onPressed: () => _delete(context, face),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: RepaintBoundary(
                key: _previewRepaintKey,
                child: Stack(
                fit: StackFit.expand,
                children: [
                  // Background image
                  _buildBgImage(imgPath),
                  // Overlay gradient
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.5, 1.0],
                        colors: [Colors.transparent, const Color(0xFF0A0A0F)],
                      ),
                    ),
                  ),
                  // Render layers preview
                  ..._buildLayerPreviews(face.layers),
                  // "Your Creation" badge
                  Positioned(
                    top: 60,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00C853),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person_rounded,
                              color: Colors.white, size: 12),
                          SizedBox(width: 4),
                          Text('Your Creation',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + favorite
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              face.title,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5),
                            ),
                            const SizedBox(height: 4),
                            Row(children: [
                              Icon(Icons.person_rounded,
                                  color: Colors.white.withValues(alpha: 0.4),
                                  size: 14),
                              const SizedBox(width: 4),
                              Text(face.designer,
                                  style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.5),
                                      fontSize: 14)),
                            ]),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => provider.toggleFavorite(face.id, isUser: true),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 52, height: 52,
                          decoration: BoxDecoration(
                            color: face.isFavorite
                                ? const Color(0xFFFF4081).withValues(alpha: 0.15)
                                : const Color(0xFF1E1E2E),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: face.isFavorite
                                  ? const Color(0xFFFF4081)
                                  : Colors.white.withValues(alpha: 0.1),
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            face.isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: face.isFavorite
                                ? const Color(0xFFFF4081)
                                : Colors.white54,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Stats
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E2E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06)),
                    ),
                    child: Row(
                      children: [
                        _stat(Icons.star_rounded, const Color(0xFFFFC107),
                            '5.0', 'Rating'),
                        _divider(),
                        _stat(Icons.layers_rounded, const Color(0xFF2979FF),
                            '${face.layers.length}', 'Widgets'),
                        _divider(),
                        _stat(Icons.label_rounded,
                            _categoryColor(face.category),
                            face.category, 'Category'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Layers info
                  if (face.layers.isNotEmpty) ...[
                    const Text('Widgets',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: face.layers.map((layer) {
                        final (icon, color, label) = _layerMeta(layer.type);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: color.withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, color: color, size: 13),
                              const SizedBox(width: 6),
                              Text(label,
                                  style: TextStyle(
                                      color: color,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(width: 4),
                              Text(
                                '${layer.fontSize.toInt()}px',
                                style: TextStyle(
                                    color: color.withValues(alpha: 0.6),
                                    fontSize: 11),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                  ],

                  if (face.description.isNotEmpty) ...[
                    const Text('Description',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(face.description,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 14,
                            height: 1.6)),
                    const SizedBox(height: 20),
                  ],

                  // Created date
                  Text(
                    'Created ${_formatDate(face.createdAt)}',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.35),
                        fontSize: 12),
                  ),

                  const SizedBox(height: 28),

                  // Export & Share button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isExporting ? null : () => _exportShare(face),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00C853),
                        disabledBackgroundColor:
                            const Color(0xFF00C853).withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: _isExporting
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2.5),
                                ),
                                SizedBox(width: 12),
                                Text('Exporting...',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700)),
                              ],
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.ios_share_rounded,
                                    color: Colors.white, size: 22),
                                SizedBox(width: 10),
                                Text('Export & Share PNG',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Edit button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () => _openEditor(face),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2979FF),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 10),
                          Text('Edit in Designer',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Download sim
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _isDownloading
                          ? null
                          : (_downloadComplete
                              ? null
                              : () async {
                                  setState(() => _isDownloading = true);
                                  await Future.delayed(
                                      const Duration(milliseconds: 1500));
                                  setState(() {
                                    _isDownloading = false;
                                    _downloadComplete = true;
                                  });
                                }),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: _downloadComplete
                              ? const Color(0xFF00C853)
                              : Colors.white.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _isDownloading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Color(0xFF2979FF), strokeWidth: 2),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _downloadComplete
                                      ? Icons.check_rounded
                                      : Icons.download_rounded,
                                  color: _downloadComplete
                                      ? const Color(0xFF00C853)
                                      : Colors.white54,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _downloadComplete
                                      ? 'Downloaded!'
                                      : 'Download Watch Face',
                                  style: TextStyle(
                                      color: _downloadComplete
                                          ? const Color(0xFF00C853)
                                          : Colors.white54,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Delete
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => _delete(context, face),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: const Color(0xFFFF4081).withValues(alpha: 0.4),
                            width: 1.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              color: Color(0xFFFF4081), size: 20),
                          SizedBox(width: 10),
                          Text('Delete Watch Face',
                              style: TextStyle(
                                  color: Color(0xFFFF4081),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBgImage(String path) {
    if (path.isEmpty) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      );
    }
    if (!kIsWeb && !path.startsWith('http')) {
      return Image.file(File(path), fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Container(color: const Color(0xFF1A1A2E)));
    }
    return Image.network(path, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Container(color: const Color(0xFF1A1A2E)));
  }

  List<Widget> _buildLayerPreviews(List<WidgetLayer> layers) {
    return layers.map((layer) {
      String text;
      final now = DateTime.now();
      switch (layer.type) {
        case 'time':
          text =
              '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
          break;
        case 'date':
          final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
          text = '${months[now.month - 1]} ${now.day}';
          break;
        case 'battery':
          text = '78%';
          break;
        default:
          text = layer.text;
      }
      return Positioned(
        left: layer.x * 0.5,
        top: layer.y * 0.5 + 60,
        child: Text(
          text,
          style: TextStyle(
            fontSize: layer.fontSize * 0.5,
            fontWeight: layer.fontWeight == 'bold'
                ? FontWeight.bold
                : FontWeight.normal,
            color: _parseColor(layer.color),
            fontStyle:
                layer.italic ? FontStyle.italic : FontStyle.normal,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.7),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _stat(IconData icon, Color color, String value, String label) =>
      Expanded(
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4), fontSize: 11)),
        ]),
      );

  Widget _divider() => Container(
      width: 1, height: 40, color: Colors.white.withValues(alpha: 0.1));

  (IconData, Color, String) _layerMeta(String type) {
    switch (type) {
      case 'time':
        return (Icons.access_time_rounded, const Color(0xFF2979FF), 'Time');
      case 'date':
        return (Icons.calendar_today_rounded, const Color(0xFF00C853), 'Date');
      case 'battery':
        return (Icons.battery_charging_full_rounded, const Color(0xFFFFC107),
            'Battery');
      default:
        return (Icons.text_fields_rounded, const Color(0xFFE040FB), 'Text');
    }
  }

  String _formatDate(DateTime dt) {
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
        'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}
