import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../models/user_watch_face.dart';
import '../services/export_service.dart';

/// Full-featured watch face editor with draggable text layers.
class EditorScreen extends StatefulWidget {
  final String? backgroundImagePath;
  final List<WidgetLayer> initialLayers;

  const EditorScreen({
    super.key,
    this.backgroundImagePath,
    this.initialLayers = const [],
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen>
    with TickerProviderStateMixin {
  late List<WidgetLayer> _layers;
  String? _selectedLayerId;
  late AnimationController _tickController;

  // Live clock / battery simulation
  late DateTime _now;
  final int _battery = 78;

  // Export
  final GlobalKey _canvasRepaintKey = GlobalKey();
  bool _isExporting = false;

  static const List<String> _colorOptions = [
    '#FFFFFF', '#2979FF', '#FF4081', '#00C853',
    '#FFC107', '#FF6D00', '#E040FB', '#00BCD4',
    '#F44336', '#9E9E9E',
  ];

  @override
  void initState() {
    super.initState();
    _layers = widget.initialLayers
        .map((l) => l.copyWith())
        .toList();
    _now = DateTime.now();

    // Tick every second to update live clock preview
    _tickController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _now = DateTime.now());
          _tickController.reset();
          _tickController.forward();
        }
      });
    _tickController.forward();
  }

  @override
  void dispose() {
    _tickController.dispose();
    super.dispose();
  }

  // ─── Layer text (live substitution) ─────────────────────────────────────────
  String _resolveText(WidgetLayer layer) {
    switch (layer.type) {
      case 'time':
        final h = _now.hour.toString().padLeft(2, '0');
        final m = _now.minute.toString().padLeft(2, '0');
        final s = _now.second.toString().padLeft(2, '0');
        return '$h:$m:$s';
      case 'date':
        final months = [
          'Jan','Feb','Mar','Apr','May','Jun',
          'Jul','Aug','Sep','Oct','Nov','Dec'
        ];
        final days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
        return '${days[_now.weekday - 1]}, ${months[_now.month - 1]} ${_now.day}';
      case 'battery':
        return '$_battery%';
      default:
        return layer.text;
    }
  }

  Color _parseColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return Colors.white;
    }
  }

  // ─── Add layer ───────────────────────────────────────────────────────────────
  void _addLayer(String type) {
    final id = const Uuid().v4();
    String defaultText;
    switch (type) {
      case 'time':
        defaultText = '00:00:00';
        break;
      case 'date':
        defaultText = 'Mon, Jan 1';
        break;
      case 'battery':
        defaultText = '100%';
        break;
      default:
        defaultText = 'Text';
    }

    setState(() {
      _layers.add(WidgetLayer(
        id: id,
        type: type,
        text: defaultText,
        x: 80 + Random().nextDouble() * 80,
        y: 80 + Random().nextDouble() * 80,
        fontSize: type == 'time' ? 36 : 22,
        fontWeight: 'bold',
        color: '#FFFFFF',
      ));
      _selectedLayerId = id;
    });
  }

  void _deleteSelected() {
    if (_selectedLayerId == null) return;
    setState(() {
      _layers.removeWhere((l) => l.id == _selectedLayerId);
      _selectedLayerId = null;
    });
  }

  WidgetLayer? get _selected =>
      _selectedLayerId == null
          ? null
          : _layers.cast<WidgetLayer?>().firstWhere(
              (l) => l?.id == _selectedLayerId,
              orElse: () => null);

  void _updateSelected(WidgetLayer updated) {
    setState(() {
      final idx = _layers.indexWhere((l) => l.id == updated.id);
      if (idx >= 0) _layers[idx] = updated;
    });
  }

  // ─── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(child: _buildCanvas()),
          _buildToolbar(),
          if (_selected != null) _buildPropertyPanel(),
        ],
      ),
    );
  }

  // ─── Export & Share ──────────────────────────────────────────────────────────
  Future<void> _exportAndShare() async {
    // Deselect any layer so selection UI is not in the PNG
    setState(() {
      _selectedLayerId = null;
      _isExporting = true;
    });

    // Wait one frame so selection UI clears
    await Future.delayed(const Duration(milliseconds: 80));

    if (!mounted) return;

    final result = await ExportService().exportAndShare(
      _canvasRepaintKey,
      'WatchFace_Export',
    );

    if (!mounted) return;
    setState(() => _isExporting = false);

    if (result.success) {
      final msg = kIsWeb
          ? 'Watch face exported!'
          : result.savedPath != null
              ? 'Saved & shared! 📁 ${result.savedPath!.split('/').last}'
              : 'Shared successfully!';
      _showSnack(msg, isSuccess: true);
    } else {
      _showSnack('Export failed: ${result.error}', isSuccess: false);
    }
  }

  void _showSnack(String msg, {bool isSuccess = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(msg, style: const TextStyle(fontSize: 13))),
        ]),
        backgroundColor:
            isSuccess ? const Color(0xFF00C853) : const Color(0xFFFF4081),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF12121A),
      title: const Text(
        'Watch Face Editor',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.close_rounded, color: Colors.white70),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        if (_selectedLayerId != null)
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                color: Color(0xFFFF4081)),
            tooltip: 'Delete layer',
            onPressed: _deleteSelected,
          ),
        // Export button
        _isExporting
            ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF00C853),
                    ),
                  ),
                ),
              )
            : IconButton(
                icon: const Icon(Icons.ios_share_rounded,
                    color: Color(0xFF00C853)),
                tooltip: 'Export & Share PNG',
                onPressed: _exportAndShare,
              ),
        TextButton.icon(
          onPressed: () => Navigator.pop(context, _layers),
          icon: const Icon(Icons.check_rounded,
              color: Color(0xFF2979FF), size: 18),
          label: const Text('Done',
              style: TextStyle(
                  color: Color(0xFF2979FF), fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ─── Canvas ──────────────────────────────────────────────────────────────────
  Widget _buildCanvas() {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _selectedLayerId = null);
      },
      child: Container(
        color: const Color(0xFF0A0A0F),
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.maxWidth;
                return Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(size * 0.15),
                    border: Border.all(
                      color: const Color(0xFF2979FF).withValues(alpha: 0.4),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2979FF).withValues(alpha: 0.2),
                        blurRadius: 24,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: RepaintBoundary(
                    key: _canvasRepaintKey,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(size * 0.15 - 2),
                      child: Stack(
                        children: [
                          // Background image
                          if (widget.backgroundImagePath != null)
                            _buildBackground(widget.backgroundImagePath!),
                          // Dark tint
                          Container(color: Colors.black.withValues(alpha: 0.15)),
                          // Grid hint (hidden during export)
                          if (!_isExporting) _buildGrid(size),
                          // Layers
                          ..._layers.map((layer) => _buildDraggableLayer(
                              layer, size)),
                          // Tap-to-deselect overlay (transparent)
                          if (_selectedLayerId != null)
                            Positioned.fill(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () =>
                                    setState(() => _selectedLayerId = null),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackground(String path) {
    if (kIsWeb) {
      return Positioned.fill(
        child: Image.network(path, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: const Color(0xFF1A1A2E))),
      );
    }
    final file = File(path);
    return Positioned.fill(
      child: Image.file(file, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Container(color: const Color(0xFF1A1A2E))),
    );
  }

  Widget _buildGrid(double size) {
    return Positioned.fill(
      child: CustomPaint(painter: _GridPainter()),
    );
  }

  Widget _buildDraggableLayer(WidgetLayer layer, double canvasSize) {
    final isSelected = layer.id == _selectedLayerId;
    final displayText = _resolveText(layer);

    return Positioned(
      left: layer.x,
      top: layer.y,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedLayerId = layer.id);
        },
        onPanUpdate: (details) {
          setState(() {
            final idx = _layers.indexWhere((l) => l.id == layer.id);
            if (idx >= 0) {
              _layers[idx] = _layers[idx].copyWith(
                x: (_layers[idx].x + details.delta.dx)
                    .clamp(0.0, canvasSize - 40),
                y: (_layers[idx].y + details.delta.dy)
                    .clamp(0.0, canvasSize - 30),
              );
            }
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            border: isSelected
                ? Border.all(
                    color: const Color(0xFF2979FF),
                    width: 1.5,
                  )
                : null,
            borderRadius: BorderRadius.circular(4),
            color: isSelected
                ? const Color(0xFF2979FF).withValues(alpha: 0.15)
                : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected)
                const Icon(Icons.drag_indicator_rounded,
                    color: Color(0xFF2979FF), size: 14),
              Text(
                displayText,
                style: TextStyle(
                  fontSize: layer.fontSize,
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
                      offset: const Offset(1, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Bottom Toolbar ──────────────────────────────────────────────────────────
  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ADD WIDGET',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _toolBtn(
                icon: Icons.access_time_rounded,
                label: 'Time',
                color: const Color(0xFF2979FF),
                onTap: () => _addLayer('time'),
              ),
              const SizedBox(width: 10),
              _toolBtn(
                icon: Icons.calendar_today_rounded,
                label: 'Date',
                color: const Color(0xFF00C853),
                onTap: () => _addLayer('date'),
              ),
              const SizedBox(width: 10),
              _toolBtn(
                icon: Icons.battery_charging_full_rounded,
                label: 'Battery',
                color: const Color(0xFFFFC107),
                onTap: () => _addLayer('battery'),
              ),
              const SizedBox(width: 10),
              _toolBtn(
                icon: Icons.text_fields_rounded,
                label: 'Text',
                color: const Color(0xFFE040FB),
                onTap: () => _addLayer('custom_text'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _toolBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Property Panel ──────────────────────────────────────────────────────────
  Widget _buildPropertyPanel() {
    final layer = _selected!;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A28),
        border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(_typeIcon(layer.type),
                  color: _typeColor(layer.type), size: 16),
              const SizedBox(width: 8),
              Text(
                _typeLabel(layer.type),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              // Delete
              GestureDetector(
                onTap: _deleteSelected,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF4081).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.delete_outline_rounded,
                      color: Color(0xFFFF4081), size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Custom text input
          if (layer.type == 'custom_text') ...[
            _sectionLabel('TEXT'),
            const SizedBox(height: 6),
            TextField(
              controller:
                  TextEditingController(text: layer.text)
                    ..selection = TextSelection.fromPosition(
                        TextPosition(offset: layer.text.length)),
              onChanged: (v) => _updateSelected(layer.copyWith(text: v)),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: _inputDecor('Enter text...'),
            ),
            const SizedBox(height: 10),
          ],

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Font size
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('SIZE  ${layer.fontSize.toInt()}px'),
                    const SizedBox(height: 4),
                    SliderTheme(
                      data: SliderThemeData(
                        activeTrackColor: const Color(0xFF2979FF),
                        inactiveTrackColor:
                            const Color(0xFF2979FF).withValues(alpha: 0.2),
                        thumbColor: const Color(0xFF2979FF),
                        overlayColor:
                            const Color(0xFF2979FF).withValues(alpha: 0.2),
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 8),
                      ),
                      child: Slider(
                        value: layer.fontSize.clamp(8, 80),
                        min: 8,
                        max: 80,
                        divisions: 36,
                        onChanged: (v) => _updateSelected(
                            layer.copyWith(fontSize: v)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Bold / Italic toggles
              Column(
                children: [
                  _sectionLabel('STYLE'),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _styleToggle(
                        label: 'B',
                        active: layer.fontWeight == 'bold',
                        bold: true,
                        onTap: () => _updateSelected(layer.copyWith(
                          fontWeight: layer.fontWeight == 'bold'
                              ? 'normal'
                              : 'bold',
                        )),
                      ),
                      const SizedBox(width: 6),
                      _styleToggle(
                        label: 'I',
                        active: layer.italic,
                        italic: true,
                        onTap: () => _updateSelected(
                            layer.copyWith(italic: !layer.italic)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),
          _sectionLabel('COLOR'),
          const SizedBox(height: 6),
          SizedBox(
            height: 32,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _colorOptions.length,
              itemBuilder: (context, i) {
                final hex = _colorOptions[i];
                final isActive = layer.color == hex;
                return GestureDetector(
                  onTap: () => _updateSelected(layer.copyWith(color: hex)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: _parseColor(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isActive
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.2),
                        width: isActive ? 2.5 : 1,
                      ),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: _parseColor(hex).withValues(alpha: 0.5),
                                blurRadius: 8,
                              )
                            ]
                          : null,
                    ),
                    child: isActive
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 14)
                        : null,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.4),
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      );

  Widget _styleToggle({
    required String label,
    required bool active,
    bool bold = false,
    bool italic = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF2979FF).withValues(alpha: 0.2)
              : const Color(0xFF1E1E2E),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active
                ? const Color(0xFF2979FF)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? const Color(0xFF2979FF) : Colors.white54,
              fontSize: 15,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w400,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecor(String hint) => InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 13),
        filled: true,
        fillColor: const Color(0xFF0A0A0F),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2979FF)),
        ),
      );

  // ─── Helpers ─────────────────────────────────────────────────────────────────
  IconData _typeIcon(String type) {
    switch (type) {
      case 'time':
        return Icons.access_time_rounded;
      case 'date':
        return Icons.calendar_today_rounded;
      case 'battery':
        return Icons.battery_charging_full_rounded;
      default:
        return Icons.text_fields_rounded;
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'time':
        return const Color(0xFF2979FF);
      case 'date':
        return const Color(0xFF00C853);
      case 'battery':
        return const Color(0xFFFFC107);
      default:
        return const Color(0xFFE040FB);
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'time':
        return 'Time Widget';
      case 'date':
        return 'Date Widget';
      case 'battery':
        return 'Battery Widget';
      default:
        return 'Text Widget';
    }
  }
}

// ─── Grid Painter ────────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 0.5;
    const step = 20.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
