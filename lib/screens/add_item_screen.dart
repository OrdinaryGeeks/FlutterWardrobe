import 'package:flutter/foundation.dart' hide Category;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';

/// Take or choose a photo of a piece of clothing, pick its category, save.
class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _picker = ImagePicker();
  final _name = TextEditingController();
  XFile? _photo;
  Uint8List? _preview;
  Category? _category;
  bool _saving = false;

  bool get _hasCamera =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 1200,
        imageQuality: 82,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        _photo = file;
        _preview = bytes;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not get a photo: $e')));
      }
    }
  }

  Future<void> _save() async {
    if (_photo == null || _category == null) return;
    setState(() => _saving = true);
    try {
      await WardrobeScope.of(context).addItem(photo: _photo!, category: _category!, name: _name.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final label = text.labelLarge?.copyWith(letterSpacing: 0.5);

    return Scaffold(
      appBar: AppBar(title: const Text('Add to closet')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: AspectRatio(
                    aspectRatio: 4 / 5,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      alignment: Alignment.center,
                      child: _preview != null
                          ? Image.memory(_preview!, fit: BoxFit.contain)
                          : Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Lay the item flat on a plain background\nfor the best look in the Mirror.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                spacing: 8,
                children: [
                  if (_hasCamera)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(_photo == null ? 'Take photo' : 'Retake'),
                      ),
                    ),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pick(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Choose photo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('CATEGORY', style: label),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in Category.values)
                    ChoiceChip(
                      label: Text(c.label),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text('NAME (OPTIONAL)', style: label),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. Blue denim jacket',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              if (_saving)
                const Center(child: CircularProgressIndicator())
              else
                FilledButton(
                  onPressed: _photo != null && _category != null ? _save : null,
                  child: const Padding(padding: EdgeInsets.all(12), child: Text('Save to closet')),
                ),
              if (_photo != null && _category == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Pick a category to save.',
                      textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
