import '../api/endpoints.dart';

/// Where an image comes from, resolved from a raw backend URL.
sealed class ImageSource {
  const ImageSource();

  String? get networkUrl => null;
  String? get assetPath => null;
}

class NetworkImageSource extends ImageSource {
  final String url;
  const NetworkImageSource(this.url);

  @override
  String? get networkUrl => url;

  @override
  bool operator ==(Object other) =>
      other is NetworkImageSource && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

class AssetImageSource extends ImageSource {
  final String path;
  const AssetImageSource(this.path);

  @override
  String? get assetPath => path;

  @override
  bool operator ==(Object other) =>
      other is AssetImageSource && other.path == path;

  @override
  int get hashCode => path.hashCode;
}

class NoImageSource extends ImageSource {
  const NoImageSource();

  @override
  bool operator ==(Object other) => other is NoImageSource;

  @override
  int get hashCode => 0;
}

const _bundledCategoriesPrefix = 'categories/';

/// Mirrors the web `ProductService.getImageUrl` rules.
ImageSource resolveImageUrl(String? raw) {
  final url = raw?.trim() ?? '';
  if (url.isEmpty) return const NoImageSource();
  if (url.startsWith('http://') || url.startsWith('https://')) {
    return NetworkImageSource(url);
  }
  if (url.startsWith('/')) {
    return NetworkImageSource('${Endpoints.baseUrl}$url');
  }
  if (url.startsWith('assets/')) {
    return AssetImageSource(url);
  }
  if (!url.contains('/')) {
    return NetworkImageSource('${Endpoints.baseUrl}/uploads/$url');
  }
  if (url.startsWith(_bundledCategoriesPrefix)) {
    return AssetImageSource('assets/images/$url');
  }
  return const NoImageSource();
}
