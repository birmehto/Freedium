import 'package:flutter_test/flutter_test.dart';
import 'package:freedium/core/services/deep_link_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DeepLinkService service;

  setUp(() => service = DeepLinkService());
  tearDown(() => service.dispose());

  group('handle', () {
    test('publishes a Medium article link', () {
      service.handle(Uri.parse('https://medium.com/@someone/a-story-abc123'));

      expect(
        service.incomingUrl.value,
        'https://medium.com/@someone/a-story-abc123',
      );
    });

    test('keeps a publication subdomain', () {
      service.handle(
        Uri.parse('https://towards-data-science.medium.com/a-story-abc123'),
      );

      expect(
        service.incomingUrl.value,
        'https://towards-data-science.medium.com/a-story-abc123',
      );
    });

    test('ignores links that are not on Medium', () {
      service.handle(Uri.parse('https://example.com/a-story'));

      expect(service.incomingUrl.value, isNull);
    });

    test('ignores a link to Medium itself', () {
      service.handle(Uri.parse('https://medium.com/'));

      expect(service.incomingUrl.value, isNull);
    });

    test('ignores a non-web scheme', () {
      service.handle(Uri.parse('mailto:someone@medium.com'));

      expect(service.incomingUrl.value, isNull);
    });

    test('is safe on a null link', () {
      service.handle(null);

      expect(service.incomingUrl.value, isNull);
    });

    test('consume clears the published link', () {
      service.handle(Uri.parse('https://medium.com/@someone/a-story-abc123'));
      service.consume();

      expect(service.incomingUrl.value, isNull);
    });
  });
}
