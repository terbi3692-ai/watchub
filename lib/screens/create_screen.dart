import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/user_watch_face.dart';
import '../providers/watch_face_provider.dart';
import '../services/cloud_storage_service.dart';
import 'editor_screen.dart';

class CreateScreen extends StatefulWidget {
  const CreateScreen({super.key});

  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _designerCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String _selectedCategory = 'AMOLED';
  XFile? _pickedImage;
  List<WidgetLayer> _layers = [];
  bool _isSaving = false;

  final List<String> _categories = ['AMOLED', 'Gaming', 'Minimal', 'Anime'];
  final _picker = ImagePicker();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _designerCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  // ─── Image Picker ─────────────────────────────────────────────────────────────
  Future<void> _pickImage(ImageSource source) async {
    try {
      final img = await _picker.pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (img != null) {
        setState(() {
          _pickedImage = img;
          _layers = []; // reset layers on new bg
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack('Could not pick image: $e', error: true);
    }
  }

  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A28),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Choose Background',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              if (!kIsWeb) ...[
                _sheetOption(
                  icon: Icons.camera_alt_rounded,
                  color: const Color(0xFF2979FF),
                  label: 'Take Photo',
                  sub: 'Use your camera',
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 12),
              ],
              _sheetOption(
                icon: Icons.photo_library_rounded,
                color: const Color(0xFF9C27B0),
                label: 'Photo Library',
                sub: 'Choose from gallery',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 12),
              _sheetOption(
                icon: Icons.palette_rounded,
                color: const Color(0xFF00C853),
                label: 'Use Gradient',
                sub: 'Pick a built-in gradient background',
                onTap: () {
                  Navigator.pop(ctx);
                  _useGradient();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _useGradient() {
    // For web/demo purposes – clear picked image and use a gradient
    setState(() {
      _pickedImage = null;
      _layers = [];
    });
    _showSnack('Using gradient background');
  }

  Widget _sheetOption({
    required IconData icon,
    required Color color,
    required String label,
    required String sub,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                  Text(sub,
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.4),
                          fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: color, size: 14),
          ],
        ),
      ),
    );
  }

  // ─── Open Editor ─────────────────────────────────────────────────────────────
  Future<void> _openEditor() async {
    final result = await Navigator.push<List<WidgetLayer>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          backgroundImagePath: _pickedImage?.path,
          initialLayers: _layers,
        ),
      ),
    );
    if (result != null) {
      setState(() => _layers = result);
      _showSnack('${_layers.length} widget${_layers.length == 1 ? '' : 's'} saved!');
    }
  }

  // ─── Save ─────────────────────────────────────────────────────────────────────
  Future<void> _saveWatchFace() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      String? savedImagePath = _pickedImage?.path;

      // Save image locally if on mobile
      if (savedImagePath != null && !kIsWeb) {
        savedImagePath =
            await CloudStorageService().saveImageLocally(savedImagePath);
      }

      final face = UserWatchFace(
        id: const Uuid().v4(),
        title: _titleCtrl.text.trim(),
        designer: _designerCtrl.text.trim().isEmpty
            ? 'You'
            : _designerCtrl.text.trim(),
        category: _selectedCategory,
        localImagePath: kIsWeb ? null : savedImagePath,
        networkImageUrl: kIsWeb ? savedImagePath : null,
        layers: _layers,
        description: _descCtrl.text.trim(),
        rating: 5.0,
        downloads: 0,
      );

      final provider = context.read<WatchFaceProvider>();
      await provider.saveUserWatchFace(face);

      if (!mounted) return;
      setState(() => _isSaving = false);

      _showSnack('Watch face published to the feed! 🎉');
      _resetForm();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnack('Failed to save: $e', error: true);
    }
  }

  void _resetForm() {
    _titleCtrl.clear();
    _designerCtrl.clear();
    _descCtrl.clear();
    setState(() {
      _pickedImage = null;
      _layers = [];
      _selectedCategory = 'AMOLED';
    });
  }

  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor:
          error ? const Color(0xFFFF4081) : const Color(0xFF2979FF),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  // ─── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            SliverToBoxAdapter(child: _buildImageSection()),
            SliverToBoxAdapter(child: _buildEditorBanner()),
            SliverToBoxAdapter(child: _buildForm()),
            SliverToBoxAdapter(child: _buildSaveButton()),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2979FF), Color(0xFF00B0FF)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.add_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              const Text('Create Watch Face',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  )),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Design your own watch face and share it with the community',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: GestureDetector(
        onTap: _showImagePicker,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: 220,
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A28),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _pickedImage != null
                  ? const Color(0xFF2979FF).withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.08),
              width: 1.5,
            ),
          ),
          child: _pickedImage != null
              ? _buildImagePreview()
              : _buildImagePlaceholder(),
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          kIsWeb
              ? Image.network(_pickedImage!.path, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Container(color: const Color(0xFF1A1A28)))
              : Image.file(File(_pickedImage!.path), fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.6),
                ],
              ),
            ),
          ),
          // Render layer count badge
          if (_layers.isNotEmpty)
            Positioned(
              top: 12, right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF2979FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_layers.length} widget${_layers.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ),
          Positioned(
            bottom: 12, left: 12, right: 12,
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF00C853), size: 16),
                const SizedBox(width: 6),
                const Text('Background selected',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
                const Spacer(),
                GestureDetector(
                  onTap: _showImagePicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Change',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(
            color: const Color(0xFF2979FF).withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF2979FF).withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: const Icon(Icons.add_photo_alternate_rounded,
              color: Color(0xFF2979FF), size: 30),
        ),
        const SizedBox(height: 14),
        const Text('Tap to add background image',
            style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('Camera, gallery or gradient',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 12)),
      ],
    );
  }

  Widget _buildEditorBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GestureDetector(
        onTap: _openEditor,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF2979FF).withValues(alpha: 0.15),
                const Color(0xFF00B0FF).withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF2979FF).withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2979FF), Color(0xFF00B0FF)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2979FF).withValues(alpha: 0.4),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(Icons.edit_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Open Watch Face Editor',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        )),
                    Text(
                      _layers.isEmpty
                          ? 'Add time, date, battery & text widgets'
                          : '${_layers.length} widget${_layers.length == 1 ? '' : 's'} configured — tap to edit',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  if (_layers.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00C853).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color:
                                const Color(0xFF00C853).withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        '${_layers.length}',
                        style: const TextStyle(
                            color: Color(0xFF00C853),
                            fontWeight: FontWeight.w800,
                            fontSize: 12),
                      ),
                    ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      color: Color(0xFF2979FF), size: 14),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader('DETAILS'),
            const SizedBox(height: 10),

            // Title
            _formField(
              controller: _titleCtrl,
              label: 'Watch Face Title *',
              hint: 'e.g. Neon Horizon',
              icon: Icons.title_rounded,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Title is required'
                  : null,
            ),
            const SizedBox(height: 12),

            // Designer
            _formField(
              controller: _designerCtrl,
              label: 'Designer Name',
              hint: 'Your name or alias',
              icon: Icons.person_rounded,
            ),
            const SizedBox(height: 12),

            // Description
            _formField(
              controller: _descCtrl,
              label: 'Description',
              hint: 'Tell users about your watch face...',
              icon: Icons.description_rounded,
              maxLines: 3,
            ),
            const SizedBox(height: 20),

            _sectionHeader('CATEGORY'),
            const SizedBox(height: 10),
            _buildCategorySelector(),
            const SizedBox(height: 20),

            // Stats preview
            _buildPreviewCard(),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String text) => Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.35),
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
      );

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          maxLines: maxLines,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.3), fontSize: 13),
            prefixIcon: maxLines == 1
                ? Icon(icon,
                    color: const Color(0xFF2979FF).withValues(alpha: 0.7),
                    size: 18)
                : null,
            filled: true,
            fillColor: const Color(0xFF1A1A28),
            contentPadding: EdgeInsets.symmetric(
                horizontal: maxLines > 1 ? 16 : 0, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFF2979FF), width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFF4081)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySelector() {
    final cats = {
      'AMOLED': {'icon': Icons.brightness_2_rounded, 'color': const Color(0xFF2979FF)},
      'Gaming': {'icon': Icons.sports_esports_rounded, 'color': const Color(0xFF00C853)},
      'Minimal': {'icon': Icons.crop_square_rounded, 'color': const Color(0xFF9C27B0)},
      'Anime': {'icon': Icons.auto_awesome_rounded, 'color': const Color(0xFFFF4081)},
    };

    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 3,
      children: _categories.map((cat) {
        final isSelected = _selectedCategory == cat;
        final color = (cats[cat]!['color'] as Color);
        final icon = (cats[cat]!['icon'] as IconData);
        return GestureDetector(
          onTap: () => setState(() => _selectedCategory = cat),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withValues(alpha: 0.15)
                  : const Color(0xFF1A1A28),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? color
                    : Colors.white.withValues(alpha: 0.1),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(icon,
                    color: isSelected
                        ? color
                        : Colors.white.withValues(alpha: 0.4),
                    size: 18),
                const SizedBox(width: 8),
                Text(cat,
                    style: TextStyle(
                      color: isSelected
                          ? color
                          : Colors.white.withValues(alpha: 0.6),
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      fontSize: 13,
                    )),
                if (isSelected) ...[
                  const Spacer(),
                  Icon(Icons.check_circle_rounded,
                      color: color, size: 14),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPreviewCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PREVIEW SUMMARY',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2)),
          const SizedBox(height: 12),
          _previewRow(
            icon: Icons.watch_rounded,
            label: 'Title',
            value: _titleCtrl.text.isEmpty ? '—' : _titleCtrl.text,
          ),
          const SizedBox(height: 8),
          _previewRow(
            icon: Icons.person_rounded,
            label: 'Designer',
            value: _designerCtrl.text.isEmpty
                ? 'You'
                : _designerCtrl.text,
          ),
          const SizedBox(height: 8),
          _previewRow(
            icon: Icons.label_rounded,
            label: 'Category',
            value: _selectedCategory,
          ),
          const SizedBox(height: 8),
          _previewRow(
            icon: Icons.image_rounded,
            label: 'Background',
            value: _pickedImage != null ? 'Custom image' : 'Gradient',
          ),
          const SizedBox(height: 8),
          _previewRow(
            icon: Icons.layers_rounded,
            label: 'Widgets',
            value: _layers.isEmpty
                ? 'None'
                : '${_layers.length} widget${_layers.length == 1 ? '' : 's'}',
          ),
        ],
      ),
    );
  }

  Widget _previewRow(
      {required IconData icon,
      required String label,
      required String value}) {
    return Row(
      children: [
        Icon(icon,
            color: const Color(0xFF2979FF).withValues(alpha: 0.6),
            size: 14),
        const SizedBox(width: 8),
        Text('$label:',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 12)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveWatchFace,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2979FF),
                disabledBackgroundColor:
                    const Color(0xFF2979FF).withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _isSaving
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        ),
                        SizedBox(width: 12),
                        Text('Saving to Cloud...',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ],
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.cloud_upload_rounded,
                            color: Colors.white, size: 22),
                        SizedBox(width: 10),
                        Text('Publish Watch Face',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _resetForm,
            child: Text('Clear Form',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
