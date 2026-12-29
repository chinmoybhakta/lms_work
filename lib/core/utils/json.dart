// API wire-format helpers. Centralized so features do not parse loosely typed
// values in different ways. Keep the sync wire format compatible with v1.
typedef J = Map<String, dynamic>;
J obj(dynamic value) => value is Map ? Map<String, dynamic>.from(value) : {};
List<J> rows(dynamic value) => value is List
    ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : [];
String s(J json, String key, [String fallback = '']) =>
    json[key]?.toString() ?? fallback;
int n(J json, String key) => (json[key] as num?)?.toInt() ?? 0;
