import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/watch_face_provider.dart';
import 'detail_screen.dart';
import 'user_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WatchFaceProvider>();
    final favorites = provider.favorites;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Favorites',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5)),
                      Text(
                        favorites.isEmpty
                            ? 'No favorites yet'
                            : '${favorites.length} saved',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 13),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (favorites.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4081).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: const Color(0xFFFF4081).withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.favorite_rounded,
                              color: Color(0xFFFF4081), size: 14),
                          const SizedBox(width: 6),
                          Text('${favorites.length}',
                              style: const TextStyle(
                                  color: Color(0xFFFF4081),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: favorites.isEmpty
                  ? _buildEmpty()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: favorites.length,
                      itemBuilder: (context, index) =>
                          _buildItem(context, favorites[index], provider),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E2E),
              shape: BoxShape.circle,
              border: Border.all(
                  color: const Color(0xFFFF4081).withValues(alpha: 0.2),
                  width: 2),
            ),
            child: Icon(Icons.favorite_border_rounded,
                color: const Color(0xFFFF4081).withValues(alpha: 0.4),
                size: 48),
          ),
          const SizedBox(height: 20),
          const Text('No Favorites Yet',
              style: TextStyle(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Tap the heart icon on any watch face\nto save it here',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 14,
                  height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, dynamic item, WatchFaceProvider provider) {
    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFF4081).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: const Color(0xFFFF4081).withValues(alpha: 0.3)),
        ),
        child: const Icon(Icons.delete_rounded,
            color: Color(0xFFFF4081), size: 26),
      ),
      confirmDismiss: (dir) async {
        provider.toggleFavorite(item.id, isUser: item.isUser);
        return false;
      },
      child: GestureDetector(
        onTap: () {
          if (item.isUser) {
            Navigator.push(context, MaterialPageRoute(
                builder: (_) => UserDetailScreen(watchFaceId: item.id)));
          } else {
            Navigator.push(context, MaterialPageRoute(
                builder: (_) => DetailScreen(watchFaceId: item.id)));
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.isUser
                  ? const Color(0xFF00C853).withValues(alpha: 0.15)
                  : const Color(0xFFFF4081).withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(16)),
                child: SizedBox(
                  width: 90, height: 90,
                  child: _buildThumb(item.imageUrl, item.isUser),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _catColor(item.category)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(item.category,
                              style: TextStyle(
                                  color: _catColor(item.category),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700)),
                        ),
                        if (item.isUser) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00C853).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('Mine',
                                style: TextStyle(
                                    color: Color(0xFF00C853),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ]),
                      const SizedBox(height: 6),
                      Text(item.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('by ${item.designer}',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.45),
                              fontSize: 12)),
                      const SizedBox(height: 6),
                      Row(children: [
                        const Icon(Icons.star_rounded,
                            color: Color(0xFFFFC107), size: 13),
                        const SizedBox(width: 3),
                        Text(item.rating.toStringAsFixed(1),
                            style: const TextStyle(
                                color: Color(0xFFFFC107),
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ]),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(children: [
                  GestureDetector(
                    onTap: () =>
                        provider.toggleFavorite(item.id, isUser: item.isUser),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4081).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.favorite_rounded,
                          color: Color(0xFFFF4081), size: 18),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      color: Colors.white38, size: 14),
                ]),
              ),
            ],
          ),
        ),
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
    return CachedNetworkImage(
      imageUrl: path,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        color: const Color(0xFF12121F),
        child: const Center(
            child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Color(0xFF2979FF)))),
      ),
      errorWidget: (_, __, ___) =>
          Container(color: const Color(0xFF12121F),
              child: const Icon(Icons.watch_rounded, color: Color(0xFF2979FF))),
    );
  }

  Color _catColor(String cat) {
    switch (cat) {
      case 'AMOLED': return const Color(0xFF2979FF);
      case 'Gaming': return const Color(0xFF00C853);
      case 'Minimal': return const Color(0xFF9C27B0);
      case 'Anime': return const Color(0xFFFF4081);
      default: return const Color(0xFF2979FF);
    }
  }
}
