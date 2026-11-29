abstract interface class LocalValues {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}
