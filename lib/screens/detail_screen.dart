import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../providers/watch_face_provider.dart';
import '../services/export_service.dart';

class DetailScreen extends StatefulWidget {
  final String watchFaceId;
  const DetailScreen({super.key, required this.watchFaceId});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen>
    with SingleTickerProviderStateMixin {
  bool _isDownloading = false;
  bool _downloadComplete = false;
  bool _isExporting = false;
  final GlobalKey _heroRepaintKey = GlobalKey();
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 1.0, end: 1.05).animate(_pulseController);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _startDownload() async {
    setState(() => _isDownloading = true);
    await Future.delayed(const Duration(milliseconds: 2500));
    setState(() {
      _isDownloading = false;
      _downloadComplete = true;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text('Watch face downloaded successfully!'),
          ],
        ),
        backgroundColor: const Color(0xFF00C853),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  String _formatDownloads(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(0)}K';
    return count.toString();
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'AMOLED':
        return const Color(0xFF2979FF);
      case 'Gaming':
        return const Color(0xFF00C853);
      case 'Minimal':
        return const Color(0xFF9C27B0);
      case 'Anime':
        return const Color(0xFFFF4081);
      default:
        return const Color(0xFF2979FF);
    }
  }

  // ─── Export & Share ──────────────────────────────────────────────────────────
  Future<void> _exportShare(String name, String imageUrl) async {
    setState(() => _isExporting = true);
    await Future.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;

    // Try to capture via RepaintBoundary first; fall back to network download
    var bytes =
        await ExportService().captureWidget(_heroRepaintKey, pixelRatio: 3.0);

    if (bytes == null) {
      // Fallback: download from network
      try {
        final response = await ExportService().captureWidget(_heroRepaintKey);
        bytes = response;
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _isExporting = false);

    if (bytes != null) {
      await ExportService().shareImage(bytes, name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Row(children: [
          Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
          SizedBox(width: 10),
          Text('Shared successfully!'),
        ]),
        backgroundColor: const Color(0xFF00C853),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WatchFaceProvider>();
    final watchFace = provider.getBuiltinById(widget.watchFaceId);

    if (watchFace == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0A0F),
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: const Center(
            child:
                Text('Not found', style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: CustomScrollView(
        slivers: [
          // Hero image app bar
          SliverAppBar(
            expandedHeight: 340,
            pinned: true,
            backgroundColor: const Color(0xFF0A0A0F),
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_rounded,
                      color: Colors.white, size: 18),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: _isExporting
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Color(0xFF00C853)),
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.ios_share_rounded,
                              color: Colors.white, size: 20),
                          onPressed: () => _exportShare(watchFace.name,
                              watchFace.previewUrl),
                        ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: RepaintBoundary(
                key: _heroRepaintKey,
                child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: watchFace.previewUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: const Color(0xFF1E1E2E),
                      child: const Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFF2979FF)),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: const Color(0xFF1E1E2E),
                      child: const Icon(Icons.watch_rounded,
                          color: Color(0xFF2979FF), size: 80),
                    ),
                  ),
                  // Gradient bottom fade
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.5, 1.0],
                        colors: [
                          Colors.transparent,
                          const Color(0xFF0A0A0F),
                        ],
                      ),
                    ),
                  ),
                ],
                ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              watchFace.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.person_rounded,
                                    color: Colors.white.withValues(alpha: 0.4),
                                    size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  watchFace.designer,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Favorite button
                      GestureDetector(
                        onTap: () => provider.toggleFavorite(watchFace.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: watchFace.isFavorite
                                ? const Color(0xFFFF4081).withValues(alpha: 0.15)
                                : const Color(0xFF1E1E2E),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: watchFace.isFavorite
                                  ? const Color(0xFFFF4081)
                                  : Colors.white.withValues(alpha: 0.1),
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            watchFace.isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: watchFace.isFavorite
                                ? const Color(0xFFFF4081)
                                : Colors.white54,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Stats row
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E2E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Row(
                      children: [
                        _buildStat(
                          icon: Icons.star_rounded,
                          iconColor: const Color(0xFFFFC107),
                          value: watchFace.rating.toStringAsFixed(1),
                          label: 'Rating',
                        ),
                        _buildDivider(),
                        _buildStat(
                          icon: Icons.download_rounded,
                          iconColor: const Color(0xFF2979FF),
                          value: _formatDownloads(watchFace.downloads),
                          label: 'Downloads',
                        ),
                        _buildDivider(),
                        _buildStat(
                          icon: Icons.label_rounded,
                          iconColor: _getCategoryColor(watchFace.category),
                          value: watchFace.category,
                          label: 'Category',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Description
                  const Text(
                    'About this Watch Face',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    watchFace.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Tags
                  const Text(
                    'Tags',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: watchFace.tags
                        .map((tag) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2979FF)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFF2979FF)
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                '#$tag',
                                style: const TextStyle(
                                  color: Color(0xFF2979FF),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ))
                        .toList(),
                  ),

                  const SizedBox(height: 32),

                  // Download button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) => Transform.scale(
                        scale: _isDownloading ? _pulseAnimation.value : 1.0,
                        child: child,
                      ),
                      child: ElevatedButton(
                        onPressed: _isDownloading
                            ? null
                            : (_downloadComplete ? null : _startDownload),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _downloadComplete
                              ? const Color(0xFF00C853)
                              : const Color(0xFF2979FF),
                          disabledBackgroundColor: _downloadComplete
                              ? const Color(0xFF00C853)
                              : const Color(0xFF2979FF).withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: _isDownloading
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Text(
                                    'Downloading...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _downloadComplete
                                        ? Icons.check_rounded
                                        : Icons.download_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    _downloadComplete
                                        ? 'Downloaded!'
                                        : 'Download Watch Face',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Secondary action: Add to favorites
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => provider.toggleFavorite(watchFace.id),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: watchFace.isFavorite
                              ? const Color(0xFFFF4081)
                              : Colors.white.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            watchFace.isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: watchFace.isFavorite
                                ? const Color(0xFFFF4081)
                                : Colors.white54,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            watchFace.isFavorite
                                ? 'Remove from Favorites'
                                : 'Add to Favorites',
                            style: TextStyle(
                              color: watchFace.isFavorite
                                  ? const Color(0xFFFF4081)
                                  : Colors.white54,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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

  Widget _buildStat({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withValues(alpha: 0.1),
    );
  }
}
