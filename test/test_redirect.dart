import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('Fetch Madinah live id', () async {
    final url = Uri.parse('https://www.youtube.com/@SaudiSunnahTv/live');
    try {
      final response = await http.get(url);
      final body = response.body;

      final canonicalRegExp = RegExp(
        r'link rel="canonical" href="https:\/\/www\.youtube\.com\/watch\?v=([^"]+)"',
      );
      final match = canonicalRegExp.firstMatch(body);

      if (match != null) {
        print('Found Video ID: ${match.group(1)}');
      } else {
        print('Video ID not found.');
      }
    } catch (e) {
      print('Error: $e');
    }
  });
}
