import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class GroupImagePanel extends StatefulWidget {
  const GroupImagePanel({
    super.key,
    required this.groupId,
    required this.uid,
    required this.storage,
  });
  final String groupId, uid;
  final FirebaseStorage storage;
  @override
  State<GroupImagePanel> createState() => _GroupImagePanelState();
}

class _GroupImagePanelState extends State<GroupImagePanel> {
  UploadTask? upload;
  StreamSubscription<TaskSnapshot>? progress;
  double fraction = 0;
  String? error;
  Uint8List? loaded;
  final path = TextEditingController();
  Future<void> choose() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final png =
          bytes.length > 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71;
      final jpeg =
          bytes.length > 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;
      if (bytes.isEmpty || bytes.length > 2 * 1024 * 1024 || (!png && !jpeg)) {
        throw StateError('Choose a JPEG or PNG under 2 MB.');
      }
      if (!mounted) return;
      final reference = widget.storage.ref(
        'groupImages/${widget.groupId}/${widget.uid}/${DateTime.now().microsecondsSinceEpoch}.${png ? 'png' : 'jpg'}',
      );
      final task = reference.putData(
        bytes,
        SettableMetadata(contentType: png ? 'image/png' : 'image/jpeg'),
      );
      setState(() {
        upload = task;
        error = null;
        fraction = 0;
      });
      progress = task.snapshotEvents.listen((s) {
        if (mounted) {
          setState(
            () => fraction = s.totalBytes == 0
                ? 0
                : s.bytesTransferred / s.totalBytes,
          );
        }
      }, onError: (Object _) {});
      await task;
      if (mounted) {
        setState(() {
          path.text = reference.fullPath;
          loaded = bytes;
          error = 'Upload confirmed. Share this path in group chat; it stays member-only.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Upload not confirmed. Choose a JPEG/PNG under 2 MB and retry with group access and a connection.',
        );
      }
    } finally {
      await progress?.cancel();
      if (mounted) setState(() => upload = null);
    }
  }

  Future<void> download() async {
    if (!path.text.startsWith('groupImages/${widget.groupId}/') ||
        path.text.contains('..')) {
      setState(() => error = 'Use an image path from this group.');
      return;
    }
    try {
      final bytes = await widget.storage
          .ref(path.text.trim())
          .getData(2 * 1024 * 1024);
      if (mounted) {
        setState(() {
          loaded = bytes;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loaded = null;
          error = 'Image unavailable. It may be removed, too large, or access was revoked.';
        });
      }
    }
  }

  @override
  void dispose() {
    progress?.cancel();
    upload?.cancel();
    path.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Shared image', style: Theme.of(context).textTheme.titleLarge),
      if (upload != null) ...[
        LinearProgressIndicator(value: fraction),
        TextButton(
          onPressed: () => upload?.cancel(),
          child: const Text('Cancel upload'),
        ),
      ],
      OutlinedButton.icon(
        onPressed: upload == null ? choose : null,
        icon: const Icon(Icons.image_outlined),
        label: const Text('Upload JPEG or PNG · max 2 MB'),
      ),
      TextField(
        controller: path,
        decoration: const InputDecoration(labelText: 'Member-only image path'),
      ),
      TextButton(
        onPressed: upload == null ? download : null,
        child: const Text('Load shared image'),
      ),
      if (error != null) Text(error!),
      if (loaded != null)
        Image.memory(
          loaded!,
          height: 180,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) =>
              const Text('The image could not be decoded.'),
        ),
    ],
  );
}
