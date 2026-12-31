import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/market.dart';

import 'live_page.dart';
import 'services.dart';

class AlbumPage extends StatelessWidget {
  const AlbumPage({super.key});
  Future<void> add(BuildContext context, LiveModel model) async {
    final consent = await prompt(
      context,
      'Select photo',
      hint: 'I have permission to publish this work from everyone pictured. Only include adults. An operator will review the photo before it appears on my profile.',
    );
    if (consent == null || !context.mounted) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxHeight: 1200,
        maxWidth: 1200,
        imageQuality: 84,
        requestFullMetadata: false,
      );
      if (picked == null || !context.mounted) return;
      if (await picked.length() > 2200000) {
        if (context.mounted) notice(context, 'Choose a smaller JPEG or PNG.');
        return;
      }
      final bytes = await picked.readAsBytes();
      if (context.mounted) {
        await model.load('upload', {
          'photo': base64Encode(bytes),
          'rights': true,
        });
      }
    } on Exception {
      if (context.mounted) {
        notice(context, 'Couldn’t read this photo. Try a different file.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => LivePage('Portfolio', action: 'album', (
    context,
    model,
    data,
  ) {
    final photos = data.rows('photos');
    return [
      const Text(
        'Choose up to six examples of your work. Only approved photos are public.',
      ),
      for (final item in photos) ...[
        const SizedBox(height: Space.lg),
        PortfolioPhoto(
          key: ValueKey(item['photo']),
          item: {'owner': data['owner'], 'photo': item['photo']},
        ),
        ListTile(
          title: Text(item['state'] == 'pending' ? 'In review' : 'Approved'),
          trailing: TextButton(
            onPressed: () async {
              if (await prompt(
                        context,
                        'Remove photo',
                        hint: 'Remove this photo from your portfolio?',
                      ) !=
                      null &&
                  context.mounted) {
                await model.load('removePhoto', {'photo': item['photo']});
              }
            },
            child: const Text('Remove'),
          ),
        ),
      ],
      const SizedBox(height: Space.xl),
      if (data['canUpload'] && photos.length < 6)
        PrimaryAction(
          'Add photo',
          icon: Icons.add_photo_alternate_outlined,
          onPressed: () => add(context, model),
        ),
    ];
  });
}

class PortfolioPhoto extends StatefulWidget {
  const PortfolioPhoto({required this.item, super.key, this.guest = false});
  final RecordData item;
  final bool guest;
  @override
  State<PortfolioPhoto> createState() => _PortfolioPhotoState();
}

class _PortfolioPhotoState extends State<PortfolioPhoto> {
  late Future<Uint8List> photo = load();
  Future<Uint8List> load() async {
    final services = Services.of(context);
    final result = widget.guest
        ? await services.photos!.call('photo', widget.item)
        : await services.market.call('preview', widget.item);
    return base64Decode(result['photo']);
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1.5,
    child: FutureBuilder<Uint8List>(
      future: photo,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(() => photo = load()),
            child: const Text('Retry photo'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(Space.radius),
          child: InteractiveViewer(
            child: Image.memory(
              snapshot.data!,
              fit: BoxFit.contain,
              semanticLabel: 'Portfolio sample',
            ),
          ),
        );
      },
    ),
  );
}
