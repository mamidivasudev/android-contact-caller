String getCurrentDateString() {
  final now = DateTime.now();
  return '${now.day.toString().padLeft(2, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.year}';
}
