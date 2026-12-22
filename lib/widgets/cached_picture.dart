import 'dart:io';

import 'package:flutter/material.dart';

import '../services/image_store.dart';

/// A picture from the store that is saved on the phone after the first load.
class CachedPicture extends StatefulWidget {
  const CachedPicture({
    super.key,
    required this.url,
    required this.placeholder,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String url;
  final Widget placeholder;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  State<CachedPicture> createState() => _CachedPictureState();
}

class _CachedPictureState extends State<CachedPicture> {
  File? _file;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant CachedPicture old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _resolve();
  }

  void _resolve() {
    final now = ImageStore.cached(widget.url);
    _file = now;
    _failed = false;
    if (now != null) return;
    final url = widget.url;
    ImageStore.fetch(url).then((f) {
      if (!mounted || url != widget.url) return;
      setState(() {
        _file = f;
        _failed = f == null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final f = _file;
    if (f == null || _failed) return widget.placeholder;
    final dpr = MediaQuery.of(context).devicePixelRatio;
    return Image.file(
      f,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      gaplessPlayback: true,
      cacheWidth: widget.width != null ? (widget.width! * dpr).round() : null,
      errorBuilder: (_, __, ___) => widget.placeholder,
    );
  }
}
