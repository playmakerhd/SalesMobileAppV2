Map<String, dynamic> withPascalKeys(Map<String, dynamic> json) {
  final out = Map<String, dynamic>.of(json);
  json.forEach((key, value) {
    if (key.isEmpty) return;
    final pascal = key[0].toUpperCase() + key.substring(1);
    out.putIfAbsent(pascal, () => value);
  });
  return out;
}

dynamic jsonValue(Map<String, dynamic> json, String key) {
  if (json.containsKey(key)) return json[key];
  if (key.isEmpty) return null;
  final camel = key[0].toLowerCase() + key.substring(1);
  if (json.containsKey(camel)) return json[camel];
  final pascal = key[0].toUpperCase() + key.substring(1);
  return json[pascal];
}
