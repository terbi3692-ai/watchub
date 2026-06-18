import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/watch_face_provider.dart';
import 'detail_screen.dart';
import 'user_detail_screen.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WatchFaceProvider>();

    final catMeta = {
      'AMOLED': (Icons.brightness_2_rounded, const Color(0xFF2979FF),
          'Pure black AMOLED optimized'),
      'Gaming': (Icons.sports_esports_rounded, const Color(0xFF00C853),
          'HUD-style & game-inspired'),
      'Minimal': (Icons.crop_square_rounded, const Color(0xFF9C27B0),
          'Clean & distraction-free'),
      'Anime': (Icons.auto_awesome_rounded, const Color(0xFFFF4081),
          'Japanese anime & manga vibes'),
    };

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Explore',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5)),
                    Text('Discover watch faces by category',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 13)),
                  ],
                ),
              ),
            ),

            // Stats row
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    _statChip(Icons.watch_rounded, const Color(0xFF2979FF),
                        '${provider.feedItems.length} Total'),
                    const SizedBox(width: 8),
                    _statChip(Icons.person_rounded, const Color(0xFF00C853),
                        '${provider.userWatchFaces.length} Created'),
                    const SizedBox(width: 8),
                    _statChip(Icons.favorite_rounded, const Color(0xFFFF4081),
                        '${provider.favorites.length} Saved'),
                  ],
                ),
              ),
            ),

            // Category lanes
            for (final cat in ['AMOLED', 'Gaming', 'Minimal', 'Anime'])
              _buildCategoryLane(context, provider, cat, catMeta[cat]!),
          ],
        ),
      ),
    );
  }

  Widget _statChip(IconData icon, Color color, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildCategoryLane(
      BuildContext context,
      WatchFaceProvider provider,
      String cat,
      (IconData, Color, String) meta) {
    final (icon, color, desc) = meta;
    final items = provider.feedItems
        .where((item) => item.category == cat)
        .toList();

    if (items.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cat,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                      Text(desc,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.4),
                              fontSize: 11)),
                    ],
                  ),
                ),
                Text('${items.length} faces',
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          SizedBox(
            height: 220,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              itemBuilder: (ctx, i) {
                final item = items[i];
                return GestureDetector(
                  onTap: () {
                    if (item.isUser) {
                      Navigator.push(ctx, MaterialPageRoute(
                          builder: (_) =>
                              UserDetailScreen(watchFaceId: item.id)));
                    } else {
                      Navigator.push(ctx, MaterialPageRoute(
                          builder: (_) =>
                              DetailScreen(watchFaceId: item.id)));
                    }
                  },
                  child: SizedBox(
                    width: 148,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E2E),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: item.isUser
                                ? color.withValues(alpha: 0.3)
                                : color.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Stack(children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(16)),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: _buildThumb(
                                        item.imageUrl, item.isUser),
                                  ),
                                ),
                                if (item.isUser)
                                  Positioned(
                                    top: 6, right: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF00C853),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: const Text('Mine',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                  ),
                              ]),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.name,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 2),
                                  Row(children: [
                                    const Icon(Icons.star_rounded,
                                        color: Color(0xFFFFC107), size: 11),
                                    const SizedBox(width: 2),
                                    Text(item.rating.toStringAsFixed(1),
                                        style: const TextStyle(
                                            color: Color(0xFFFFC107),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600)),
                                  ]),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildThumb(String path, bool isUser) {
    if (path.isEmpty) {
      return Container(color: const Color(0xFF12121F),
          child: const Icon(Icons.watch_rounded, color: Color(0xFF2979FF)));
    }
    if (isUser && !kIsWeb && !path.startsWith('http')) {
      return Image.file(File(path), fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Container(color: const Color(0xFF12121F)));
    }
    return CachedNetworkImage(imageUrl: path, fit: BoxFit.cover,
        placeholder: (_, __) => Container(color: const Color(0xFF12121F)),
        errorWidget: (_, __, ___) =>
            Container(color: const Color(0xFF12121F)));
  }
}
