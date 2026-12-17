import 'package:flutter/material.dart';

/// Network image with a placeholder while loading and a fallback icon
/// on error, so a broken URL never crashes or breaks the layout.
class NetworkImageBox extends StatelessWidget {
  const NetworkImageBox(this.url, {super.key, this.fit = BoxFit.contain});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (url.isEmpty) return _fallback(scheme);
    return Image.network(
      url,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : Center(
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                ),
              ),
            ),
      errorBuilder: (context, error, stack) => _fallback(scheme),
    );
  }

  Widget _fallback(ColorScheme scheme) => Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: scheme.outline,
          size: 32,
        ),
      );
}
