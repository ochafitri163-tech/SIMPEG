import 'package:flutter_test/flutter_test.dart';
import 'package:simpeg_mobile/login_screen.dart';
import 'package:simpeg_mobile/services/api_service.dart';

void main() {
  group('ApiService production host & HTTPS resolution', () {
    const prodHost = 'https://simpeg.pdamindramayu.co.id';

    test('resolveRootHost and baseUrl default directly to production host when API_HOST is unset', () {
      expect(ApiService.resolveRootHost(envHost: ''), prodHost);
      expect(ApiService.rootHost, prodHost);
      expect(ApiService.baseUrl, '$prodHost/api/v1');

      expect(
        ApiService.resolveRootHost(envHost: 'http://10.0.2.2:8000/'),
        'http://10.0.2.2:8000',
      );
    });

    test('resolveLoginHosts targets production host by default and honors explicit API_HOST override', () {
      expect(ApiService.resolveLoginHosts(envHost: ''), [prodHost]);
      expect(
        ApiService.resolveLoginHosts(envHost: 'http://127.0.0.1:8000/'),
        ['http://127.0.0.1:8000'],
      );
    });

    test('resolveUrl upgrades same-host HTTP URLs and remaps localhost to production HTTPS', () {
      expect(
        ApiService.resolveUrl(
          'http://simpeg.pdamindramayu.co.id/storage/pengaduan_bukti/foto.jpg',
          hostOverride: prodHost,
        ),
        '$prodHost/api/v1/storage/pengaduan_bukti/foto.jpg',
      );

      expect(
        ApiService.resolveUrl(
          'http://127.0.0.1:8000/storage/pengaduan_bukti/a.jpg',
          hostOverride: prodHost,
        ),
        '$prodHost/api/v1/storage/pengaduan_bukti/a.jpg',
      );

      expect(
        ApiService.resolveUrl(
          '/storage/pengumuman/banner.png',
          hostOverride: prodHost,
        ),
        '$prodHost/api/v1/storage/pengumuman/banner.png',
      );

      expect(
        ApiService.resolveUrl(
          'uploads/dokumen/sk.pdf',
          hostOverride: prodHost,
        ),
        '$prodHost/uploads/dokumen/sk.pdf',
      );

      expect(
        ApiService.resolveUrl(
          'http://simpeg.pdamindramayu.co.id/uploads/dokumen/sk.pdf',
          hostOverride: prodHost,
        ),
        '$prodHost/uploads/dokumen/sk.pdf',
      );

      const supabaseUrl =
          'https://jyywrknlkqwmiqokmcju.supabase.co/storage/v1/object/public/pengaduan-bukti/a.jpg';
      expect(
        ApiService.resolveUrl(supabaseUrl, hostOverride: prodHost),
        supabaseUrl,
      );
    });

    test('LoginScreen uses configured production Cloudflare Turnstile site key', () {
      expect(LoginScreen.turnstileSiteKey, '0x4AAAAAAGcOhn2TwEZb5YRK');
    });
  });
}
