const String kNeyhraBaseUrl = 'https://comic.neyhraplayground.my.id';

String normalizeNeyhraUrl(String? raw) {
  final s = (raw ?? '').trim();
  if (s.isEmpty) return '';
  if (s.startsWith('data:') || s.startsWith('http://') || s.startsWith('https://')) {
    return s;
  }
  if (s.startsWith('//')) return 'https:$s';
  if (s.startsWith('/')) return '$kNeyhraBaseUrl$s';
  return '$kNeyhraBaseUrl/$s';
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}
