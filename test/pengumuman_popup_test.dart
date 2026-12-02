import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simpeg_mobile/models/pengumuman_model.dart';
import 'package:simpeg_mobile/widgets/pengumuman_card.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  Pengumuman buildSample({
    String prioritas = 'umum',
    String? lampiranUrl,
    String? lampiranNama,
  }) {
    return Pengumuman(
      id: 42,
      judul: 'Pemberitahuan Apel Pagi Pegawai',
      isi:
          'Seluruh pegawai dimohon mengikuti apel pagi tepat waktu di halaman kantor pusat.',
      aktif: true,
      prioritas: prioritas,
      disematkan: false,
      targetRoles: const [],
      pembuat: 'Bagian SDM',
      tanggalPublikasi: DateTime(2026, 11, 26, 14, 24),
      lampiranUrl: lampiranUrl,
      lampiranNama: lampiranNama,
    );
  }

  testWidgets(
      'showPengumumanPopup renders frosted glassmorphism without overflow on narrow phone and dismisses via Nanti',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pengumuman = buildSample();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showPengumumanPopup(context, pengumuman),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('PENGUMUMAN TERBARU'), findsOneWidget);
    expect(find.text('INFO'), findsOneWidget);
    expect(find.text('Pemberitahuan Apel Pagi Pegawai'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);
    expect(find.text('Baca Detail'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();
    expect(find.text('PENGUMUMAN TERBARU'), findsNothing);
  });

  testWidgets(
      'showPengumumanPopup renders PENTING with file attachment in dark mode and opens detail on Baca Detail',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pengumuman = buildSample(
      prioritas: 'penting',
      lampiranUrl: 'https://example.com/surat_edaran.pdf',
      lampiranNama: 'surat_edaran.pdf',
    );

    await tester.pumpWidget(
      MaterialApp(
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showPengumumanPopup(context, pengumuman),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('PENGUMUMAN PENTING'), findsOneWidget);
    expect(find.text('PENTING'), findsOneWidget);
    expect(find.text('surat_edaran.pdf'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Baca Detail'));
    await tester.pumpAndSettle();

    expect(find.text('PENGUMUMAN PENTING'), findsNothing);
    expect(find.text('Pemberitahuan Apel Pagi Pegawai'), findsOneWidget);
    expect(find.text('Bagian SDM'), findsOneWidget);
  });

  testWidgets(
      'showPengumumanDetail renders frosted glass sheet without overflow on narrow phone and dismisses via close button',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pengumuman = Pengumuman(
      id: 77,
      judul: 'test',
      isi: 'ts',
      aktif: true,
      prioritas: 'umum',
      disematkan: false,
      targetRoles: const [],
      pembuat: 'SDM PERUMDAM',
      tanggalPublikasi: DateTime(2026, 11, 26, 14, 24),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showPengumumanDetail(context, pengumuman),
                child: const Text('Detail'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('INFO'), findsOneWidget);
    expect(find.text('26 Nov 2026, 14:24'), findsOneWidget);
    expect(find.text('SDM PERUMDAM'), findsOneWidget);
    expect(find.text('test'), findsOneWidget);
    expect(find.text('ts'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('SDM PERUMDAM'), findsNothing);
  });

  testWidgets(
      'showPengumumanDetail renders PENTING with document attachment in dark mode',
      (tester) async {
    final pengumuman = buildSample(
      prioritas: 'penting',
      lampiranUrl: 'https://example.com/lampiran_penting.pdf',
      lampiranNama: 'lampiran_penting.pdf',
    );

    await tester.pumpWidget(
      MaterialApp(
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showPengumumanDetail(context, pengumuman),
                child: const Text('Detail'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.text('PENTING'), findsOneWidget);
    expect(find.text('lampiran_penting.pdf'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
