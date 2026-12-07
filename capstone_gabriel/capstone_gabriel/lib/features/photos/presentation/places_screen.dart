import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../maps/domain/map_location.dart';
import '../../maps/presentation/map_providers.dart';
import '../domain/saved_photo.dart';
import 'photo_providers.dart';

class PlacesScreen extends ConsumerStatefulWidget {
  const PlacesScreen({super.key});

  @override
  ConsumerState<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends ConsumerState<PlacesScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _note = TextEditingController();
  String? _tempPath; // captured photo not yet saved
  MapLocation? _loc;
  StorageMode _mode = StorageMode.cloud;
  bool _locating = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _takePhoto() async {
    try {
      final path = await ref.read(cameraServiceProvider).takePicture();
      if (path == null || !mounted) return;
      setState(() => _tempPath = path);
      _autoLocate();
    } catch (_) {
      if (mounted) _snack('Could not open the camera.');
    }
  }

  /// Best effort: tag the photo with the current GPS position.
  Future<void> _autoLocate() async {
    if (_loc != null) return;
    setState(() => _locating = true);
    try {
      final loc = await ref.read(mapRepositoryProvider).currentLocation();
      if (mounted && _loc == null) setState(() => _loc = loc);
    } catch (_) {
      // Location is optional; the user can add one with "Add".
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _changeLocation() async {
    final loc = await context.push<MapLocation>('/map/pick');
    if (loc != null && mounted) setState(() => _loc = loc);
  }

  void _reset() {
    _name.clear();
    _note.clear();
    setState(() {
      _tempPath = null;
      _loc = null;
    });
  }

  Future<void> _save() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null || _tempPath == null) return;
    if (!_form.currentState!.validate()) return;

    setState(() => _busy = true);
    try {
      final photo = SavedPhoto(
        photoId: newPhotoId(),
        userId: user.uid,
        name: _name.text.trim(),
        address: _loc?.address ?? '',
        latitude: _loc?.latitude,
        longitude: _loc?.longitude,
        note: _note.text.trim(),
        imagePath: '', // set by the repository after copying the file
        storage: _mode,
        createdAt: DateTime.now().toUtc(),
        syncStatus: PhotoSync.pending,
      );
      await ref.read(photosProvider.notifier).save(photo, _tempPath!);
      if (!mounted) return;
      final cloud = _mode == StorageMode.cloud;
      _reset();
      _snack(cloud ? 'Saved. Backed up when online.' : 'Saved on this device.');
    } catch (_) {
      if (mounted) _snack('Could not save the photo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(SavedPhoto photo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this place?'),
        content: Text('${photo.name}\nThe photo will be removed from this device.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await ref.read(photosProvider.notifier).remove(photo);
  }

  void _makeEvent(SavedPhoto photo) {
    final uri = Uri(path: '/event/new', queryParameters: {
      'title': photo.name,
      if (photo.address.isNotEmpty) 'location': photo.address,
      if (photo.latitude != null) 'lat': '${photo.latitude}',
      if (photo.longitude != null) 'lng': '${photo.longitude}',
    });
    context.push(uri.toString());
  }

  void _view(SavedPhoto photo) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Image.file(
                File(photo.imagePath),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Photo file not found on this device.'),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(photo.note.isEmpty
                  ? photo.name
                  : '${photo.name}\n${photo.note}'),
            ),
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final photos = ref.watch(photosProvider);

    return AppScaffold(
      title: 'Photo & saved place',
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          _capture(t),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text('Saved places',
                    style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              TextButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Take photo'),
              ),
            ],
          ),
          photos.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Could not load saved places.\n$e'),
            ),
            data: (items) => items.isEmpty
                ? const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No saved places yet. Take a photo of a place '
                          'you want to visit later.'),
                    ),
                  )
                : Column(
                    children: [
                      for (final p in items) ...[
                        _PlaceCard(
                          photo: p,
                          onView: () => _view(p),
                          onMakeEvent: () => _makeEvent(p),
                          onDelete: () => _delete(p),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _capture(TextTheme t) {
    if (_tempPath == null) {
      return Card(
        child: InkWell(
          onTap: _takePhoto,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 170,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.photo_camera_outlined,
                    size: 40, color: AppColors.muted),
                const SizedBox(height: 8),
                Text('Take a photo of a place to visit later',
                    style: t.bodyMedium?.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
        ),
      );
    }

    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Image.file(File(_tempPath!), fit: BoxFit.cover),
            ),
          ),
          Row(
            children: [
              Text('Just captured',
                  style: t.bodySmall?.copyWith(color: AppColors.muted)),
              const Spacer(),
              TextButton(onPressed: _takePhoto, child: const Text('Retake')),
              TextButton(onPressed: _reset, child: const Text('Discard')),
            ],
          ),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Place name'),
            textInputAction: TextInputAction.next,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.place_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _locating
                      ? 'Finding location…'
                      : (_loc == null ? 'No location yet' : _loc!.address),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: _changeLocation,
                child: Text(_loc == null ? 'Add →' : 'Change →'),
              ),
            ],
          ),
          TextFormField(
            controller: _note,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          Text('Save photo & place to',
              style: t.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          SegmentedButton<StorageMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                  value: StorageMode.device, label: Text('Device only')),
              ButtonSegment(
                  value: StorageMode.cloud, label: Text('Device + cloud')),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 6),
          Text('Offline? Saved here now, backed up when online.',
              style: t.bodySmall?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save for later'),
          ),
        ],
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  final SavedPhoto photo;
  final VoidCallback onView;
  final VoidCallback onMakeEvent;
  final VoidCallback onDelete;
  const _PlaceCard({
    required this.photo,
    required this.onView,
    required this.onMakeEvent,
    required this.onDelete,
  });

  String get _status {
    if (photo.storage == StorageMode.device) return 'Device only';
    return photo.syncStatus == PhotoSync.synced
        ? 'Device + cloud · backed up'
        : 'Device + cloud · waiting to back up';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            GestureDetector(
              onTap: onView,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Image.file(
                    File(photo.imagePath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.border,
                      child: const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(photo.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  if (photo.address.isNotEmpty)
                    Text(photo.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: AppColors.muted)),
                  Text(_status,
                      style: t.labelSmall?.copyWith(color: AppColors.muted)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onMakeEvent,
                      child: const Text('Make event →'),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}