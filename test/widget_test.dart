import 'package:finallink/main.dart';
import 'package:finallink/src/core/platform_detect.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FinalLink home renders', (WidgetTester tester) async {
    await tester.pumpWidget(const FinalLinkApp());
    expect(find.text('FinalLink'), findsWidgets);
    // "Unduh" muncul dua kali: judul layar besar (AScreenTitle) + label
    // navigasi (v1.3.0 Liquid Glass / Tahoe).
    expect(find.text('Unduh'), findsNWidgets(2));
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Cari link final'), findsOneWidget);
    expect(find.text('PLATFORM'), findsOneWidget);
  });

  test('platform detection', () {
    expect(
      detectPlatform(Uri.parse('https://youtu.be/dQw4w9WgXcQ')),
      DlPlatform.youtube,
    );
    expect(
      detectPlatform(Uri.parse('https://bit.ly/abc123')),
      DlPlatform.shortlink,
    );
    expect(
      detectPlatform(Uri.parse('https://mega.nz/file/abc#key')),
      DlPlatform.mega,
    );
    expect(
      detectPlatform(Uri.parse('https://www.tiktok.com/@x/video/1')),
      DlPlatform.tiktok,
    );
    expect(
      detectPlatform(Uri.parse('https://example.com/film.mp4')),
      DlPlatform.direct,
    );
    expect(
      detectPlatform(Uri.parse('https://www.dropbox.com/s/abc/film.mp4?dl=0')),
      DlPlatform.dropbox,
    );
    expect(
      detectPlatform(Uri.parse(
        'https://drive.google.com/file/d/1AbC2dEf/view?usp=sharing',
      )),
      DlPlatform.googledrive,
    );
    expect(
      detectPlatform(Uri.parse('https://www.mediafire.com/file/abc/x.zip')),
      DlPlatform.mediafire,
    );
    expect(
      detectPlatform(Uri.parse('https://pixeldrain.com/u/abc123')),
      DlPlatform.pixeldrain,
    );
    expect(
      detectPlatform(Uri.parse('https://gofile.io/d/abc123')),
      DlPlatform.gofile,
    );
    expect(
      detectPlatform(Uri.parse('https://ouo.io/abc123')),
      DlPlatform.shortlink,
    );
  });
}
