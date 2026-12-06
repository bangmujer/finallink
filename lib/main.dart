import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:macos_ui/macos_ui.dart' as mac;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/core/debug_log.dart';
import 'src/core/download_engine.dart';
import 'src/core/link_resolver.dart';
import 'src/core/platform_detect.dart';
import 'src/platforms/social/cobalt_client.dart';
import 'src/ui/adaptive.dart';
import 'src/ui/platform_style.dart';

/// Foreground-service callback (top-level, required by the plugin).
/// The handler is intentionally idle: the download itself runs in the
/// main isolate — the service only keeps the process alive + shows
/// the notification, exactly like MDM's foreground download session.
@pragma('vm:entry-point')
void downloadServiceCallback() {
  FlutterForegroundTask.setTaskHandler(_DownloadTaskHandler());
}

class _DownloadTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onReceiveData(Object data) {}
}

void main() {
  dlog('[app] FinalLink v1.3.2 dimulai — log debug aktif');
  // Foreground service hanya ada di Android/iOS — di desktop (macOS /
  // Windows / Linux) unduhan jalan biasa tanpa service.
  if (Platform.isAndroid || Platform.isIOS) {
    FlutterForegroundTask.initCommunicationPort();
  }
  runApp(const FinalLinkApp());
}

class FinalLinkApp extends StatelessWidget {
  const FinalLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Cangkang per platform (Material / Cupertino / Mac / Fluent / GTK)
    // dipilih di AdaptiveApp; logika di HomePage tetap satu.
    return const AdaptiveApp(home: HomePage());
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  final _linkCtrl = TextEditingController();
  bool _busy = false;
  String? _error;
  ResolveResult? _result;
  final Map<int, double> _progress = {};
  final Map<int, bool> _downloading = {};
  CancelToken? _cancelToken;

  // CupertinoTabScaffold mengatur tab-nya sendiri; controller ini yang
  // menyinkronkannya dengan _tab (mis. tombol "Isi cookie Terabox").
  final _cupertinoTabs = CupertinoTabController();

  List<HistoryItem> _history = [];
  String _teraboxNdus = '';
  String _cobaltInstance = defaultCobaltInstance;
  int _connections = 32;
  // Filter riwayat: 0 Semua, 1 Berjalan, 2 Selesai.
  int _historyFilter = 0;
  // Tampilkan cookie ndus sebagai teks (tombol mata di Pengaturan).
  bool _showNdus = false;
  final _ndusCtrl = TextEditingController();
  final _cobaltCtrl = TextEditingController();
  DateTime? _dlStart;
  String _speed = '';
  int _lastFgPct = -1;
  // Log debug: tiap baris baru memicu setState supaya tampilan log di
  // tab Pengaturan ikut bergerak tanpa perlu pindah tab.
  late final VoidCallback _logListener;

  @override
  void initState() {
    super.initState();
    _logListener = () {
      if (mounted) setState(() {});
    };
    addDebugLogListener(_logListener);
    _cupertinoTabs.addListener(() {
      if (_tab != _cupertinoTabs.index) {
        setState(() => _tab = _cupertinoTabs.index);
      }
    });
    _initForegroundService();
    _loadPrefs();
    _reloadHistory();
  }

  @override
  void dispose() {
    removeDebugLogListener(_logListener);
    _cupertinoTabs.dispose();
    super.dispose();
  }

  void _goToTab(int i) {
    setState(() => _tab = i);
    if (currentStyle == AppStyle.cupertino) _cupertinoTabs.index = i;
  }

  /// Jumlah unduhan yang sedang berjalan (untuk "N aktif" di judul Unduh).
  int get _activeCount => _downloading.values.where((v) => v).length;

  void _initForegroundService() {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'finallink_download',
        channelName: 'FinalLink Downloads',
        channelDescription: 'Notifikasi saat FinalLink mengunduh file.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  Future<void> _startFgService(String title) async {
    if (!Platform.isAndroid) return;
    if (await FlutterForegroundTask.isRunningService) return;
    await FlutterForegroundTask.startService(
      serviceId: 256,
      notificationTitle: 'FinalLink mengunduh',
      notificationText: title,
      callback: downloadServiceCallback,
    );
  }

  Future<void> _stopFgService() async {
    if (!Platform.isAndroid) return;
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _teraboxNdus = prefs.getString('terabox_ndus') ?? '';
      _cobaltInstance =
          prefs.getString('cobalt_instance') ?? defaultCobaltInstance;
      _connections = prefs.getInt('connections') ?? 32;
      _ndusCtrl.text = _teraboxNdus;
      _cobaltCtrl.text = _cobaltInstance;
    });
  }

  Future<void> _reloadHistory() async {
    final items = await loadHistory();
    if (mounted) setState(() => _history = items);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    final url = extractUrl(text);
    if (url != null) {
      _linkCtrl.text = url;
    } else if (text.isNotEmpty) {
      _linkCtrl.text = text.trim();
    }
  }

  Future<void> _resolve() async {
    // Baris ini dicatat dulu, sebelum apa pun: kalau baris ini tidak
    // muncul di Log debug, berarti ketukan tombol tidak sampai ke kode
    // sama sekali (masalah UI), bukan masalah jaringan.
    dlog('[tombol] Cari link final ditekan');
    final raw = _linkCtrl.text.trim();
    if (raw.isEmpty) {
      dlog('[resolve] kolom link kosong — batal');
      return;
    }
    final started = DateTime.now();
    // _busy dinyalakan DULU supaya tombol langsung menunjukkan
    // "Mencari…": dulu URL diurai sebelum setState, jadi kalau
    // penguraian gagal, tombol diam total tanpa pesan apa pun.
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
      _progress.clear();
      _downloading.clear();
    });
    try {
      final url = extractUrl(raw) ?? normalizeUrl(raw);
      dlog('[resolve] mulai: $url');
      // Global guard: no matter what stalls inside, the button must
      // always come back with a result or a readable error — never a
      // permanent "Mencari…".
      final res = await resolveLink(
        url,
        teraboxNdus: _teraboxNdus.isEmpty ? null : _teraboxNdus,
        cobaltInstance: _cobaltInstance,
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw TimeoutException(
          'Waktu habis (60 detik) — koneksi lambat atau server tidak '
          'merespons. Coba lagi.',
        ),
      );
      final ms = DateTime.now().difference(started).inMilliseconds;
      dlog(
        '[resolve] selesai ${ms}ms: ${res.candidates.length} kandidat, '
        'platform ${platformLabel(res.platform)}',
      );
      if (!mounted) return;
      setState(() => _result = res);
    } on TimeoutException catch (e) {
      dlog('[resolve] TIMEOUT 60 detik');
      if (!mounted) return;
      setState(() => _error = e.message ?? 'Waktu habis. Coba lagi.');
    } catch (e) {
      // Log menyimpan tipe + pesan lengkap; yang ditampilkan ke layar
      // tetap versi pendek tanpa awalan "Exception: ".
      dlog('[resolve] ERROR (${e.runtimeType}): $e');
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        // Tutup keyboard supaya hasil / pesan error langsung terlihat:
        // di v1.3.0 error-nya ada tapi ketutup keyboard, makanya
        // kelihatan seperti tombol tidak merespons.
        FocusScope.of(context).unfocus();
      }
    }
  }

  /// Tes koneksi: tiga probe cepat untuk membedakan "app ini tidak
  /// punya internet sama sekali" dari "cuma host tertentu yang diblokir".
  /// - generate_204 (Google): kalau ini gagal, app tidak bisa keluar
  ///   internet sama sekali (cek data seluler per-app / WiFi).
  /// - youtube.com: kalau Google lolos tapi ini gagal, YouTube yang
  ///   diblokir di jaringan HP.
  /// - instance Cobalt: pembanding untuk jalur sosial.
  Future<void> _testConnection() async {
    dlog('[tes-koneksi] mulai');
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        validateStatus: (_) => true,
      ),
    );
    for (final u in [
      'https://connectivitycheck.gstatic.com/generate_204',
      'https://www.youtube.com/',
      'https://rue-cobalt.xenon.zone/',
    ]) {
      final t = DateTime.now();
      try {
        final r = await dio.get(u);
        dlog(
          '[tes-koneksi] $u → HTTP ${r.statusCode} '
          '(${DateTime.now().difference(t).inMilliseconds}ms)',
        );
      } catch (e) {
        dlog('[tes-koneksi] $u → GAGAL: ${netErr(e)}');
      }
    }
    dlog('[tes-koneksi] selesai');
  }

  Future<void> _download(int index, Candidate c) async {
    setState(() {
      _downloading[index] = true;
      _progress[index] = 0;
      _dlStart = DateTime.now();
      _speed = '';
    });
    _cancelToken = CancelToken();
    var fgStarted = false;
    try {
      await _startFgService(c.title);
      fgStarted = true;
      final path = await downloadCandidate(
        c,
        platformLabel(_result!.platform),
        cancelToken: _cancelToken,
        connections: _connections,
        onProgress: (received, total) {
          if (!mounted) return;
          final now = DateTime.now();
          final elapsed = now.difference(_dlStart!).inMilliseconds;
          final speed = elapsed > 500
              ? formatSpeed((received * 1000) ~/ elapsed)
              : _speed;
          final pct = total > 0 ? (received / total * 100).round() : 0;
          if (fgStarted && pct % 10 == 0 && pct != _lastFgPct) {
            _lastFgPct = pct;
            FlutterForegroundTask.updateService(
              notificationText: '${c.title} — $pct% · $speed',
            );
          }
          setState(() {
            _progress[index] = total > 0 ? received / total : 0;
            _speed = speed;
          });
        },
      );
      if (!mounted) return;
      showAppMessage(context, 'Tersimpan: $path');
      await _reloadHistory();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) return;
      if (!mounted) return;
      showAppMessage(context, 'Gagal: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      showAppMessage(context, 'Gagal: $e');
    } finally {
      _lastFgPct = -1;
      await _stopFgService();
      if (mounted) {
        setState(() {
          _downloading[index] = false;
        });
      }
    }
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('terabox_ndus', _ndusCtrl.text.trim());
    await prefs.setString('cobalt_instance', _cobaltCtrl.text.trim());
    await prefs.setInt('connections', _connections);
    setState(() {
      _teraboxNdus = _ndusCtrl.text.trim();
      _cobaltInstance = _cobaltCtrl.text.trim().isEmpty
          ? defaultCobaltInstance
          : _cobaltCtrl.text.trim();
    });
    if (!mounted) return;
    showAppMessage(context, 'Pengaturan tersimpan');
  }

  @override
  Widget build(BuildContext context) {
    final style = currentStyle;
    final pages = [_downloadTab(), _historyTab(), _settingsTab()];

    // iOS — Cupertino: tab bar bawah. Tanpa navigation bar: tiap halaman
    // menggambar judul besarnya sendiri (AScreenTitle) ala mockup
    // Liquid Glass v2.
    if (style == AppStyle.cupertino) {
      return CupertinoTabScaffold(
        controller: _cupertinoTabs,
        tabBar: CupertinoTabBar(
          items: const [
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.cloud_download),
              label: 'Unduh',
            ),
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.clock),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.settings),
              label: 'Pengaturan',
            ),
          ],
        ),
        tabBuilder: (context, index) => CupertinoTabView(
          builder: (_) => CupertinoPageScaffold(
            child: SafeArea(child: pages[index]),
          ),
        ),
      );
    }

    // macOS — gaya Mac: sidebar kiri + jendela (macos_ui), arah Tahoe v2:
    // seksi Menu + Platform, footer versi.
    if (style == AppStyle.macos) {
      return mac.MacosWindow(
        titleBar: const mac.TitleBar(title: Text('FinalLink')),
        sidebar: mac.Sidebar(
          minWidth: 200,
          builder: (context, scrollController) => Column(
            children: [
              Expanded(
                child: mac.SidebarItems(
                  currentIndex: _tab,
                  // Item 0-2 = tab utama; item 3-5 = platform (ke Unduh).
                  onChanged: (i) => _goToTab(i < 3 ? i : 0),
                  items: const [
                    mac.SidebarItem(label: Text('Menu'), section: true),
                    mac.SidebarItem(
                      leading: mac.MacosIcon(CupertinoIcons.cloud_download),
                      label: Text('Unduh'),
                    ),
                    mac.SidebarItem(
                      leading: mac.MacosIcon(CupertinoIcons.clock),
                      label: Text('Riwayat'),
                    ),
                    mac.SidebarItem(
                      leading: mac.MacosIcon(CupertinoIcons.settings),
                      label: Text('Pengaturan'),
                    ),
                    mac.SidebarItem(label: Text('Platform'), section: true),
                    mac.SidebarItem(
                      leading: mac.MacosIcon(CupertinoIcons.square_grid_2x2),
                      label: Text('Terabox'),
                    ),
                    mac.SidebarItem(
                      leading: mac.MacosIcon(CupertinoIcons.play),
                      label: Text('YouTube'),
                    ),
                    mac.SidebarItem(
                      leading: mac.MacosIcon(CupertinoIcons.cloud),
                      label: Text('MEGA'),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'FinalLink v1.3.2 · macOS Tahoe',
                  style: TextStyle(fontSize: 11, color: kMuted),
                ),
              ),
            ],
          ),
        ),
        child: pages[_tab],
      );
    }

    // Windows — Fluent: NavigationView + panel kiri (fluent_ui).
    // Item platform (Terabox/YouTube/MEGA) membuka tab Unduh.
    if (style == AppStyle.fluent) {
      return fluent.NavigationView(
        pane: fluent.NavigationPane(
          selected: _tab,
          onChanged: (i) => _goToTab(i < 3 ? i : 0),
          items: [
            fluent.PaneItem(
              icon: const Icon(fluent.FluentIcons.download),
              title: const Text('Unduh'),
              body: pages[0],
            ),
            fluent.PaneItem(
              icon: const Icon(fluent.FluentIcons.history),
              title: const Text('Riwayat'),
              body: pages[1],
            ),
            fluent.PaneItem(
              icon: const Icon(fluent.FluentIcons.settings),
              title: const Text('Pengaturan'),
              body: pages[2],
            ),
            fluent.PaneItem(
              icon: const Icon(fluent.FluentIcons.cloud),
              title: const Text('Terabox'),
              body: pages[0],
            ),
            fluent.PaneItem(
              icon: const Icon(fluent.FluentIcons.play),
              title: const Text('YouTube'),
              body: pages[0],
            ),
            fluent.PaneItem(
              icon: const Icon(fluent.FluentIcons.cloud_download),
              title: const Text('MEGA'),
              body: pages[0],
            ),
          ],
        ),
      );
    }

    // Linux — GTK/adaptif: rail navigasi kiri + konten.
    // Tujuan platform (Terabox/YouTube/MEGA) membuka tab Unduh.
    if (style == AppStyle.gtk) {
      return Scaffold(
        appBar: AppBar(title: const Text('FinalLink')),
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _tab,
              onDestinationSelected: (i) => _goToTab(i < 3 ? i : 0),
              labelType: NavigationRailLabelType.all,
              trailing: const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'v1.3.2',
                  style: TextStyle(fontSize: 11, color: kMuted),
                ),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.download),
                  label: Text('Unduh'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.history),
                  label: Text('Riwayat'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings),
                  label: Text('Pengaturan'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.grid_view),
                  label: Text('Terabox'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.play_arrow),
                  label: Text('YouTube'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.cloud),
                  label: Text('MEGA'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: pages[_tab]),
          ],
        ),
      );
    }

    // Android — Material 3: tab bawah (tanpa app bar — judul besar ada di
    // tiap halaman, ala mockup Liquid Glass v2).
    return Scaffold(
      body: SafeArea(child: pages[_tab]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: _goToTab,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.download),
            label: 'Unduh',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }

  Widget _downloadTab() {
    final active = _activeCount;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AScreenTitle(
          'Unduh',
          trailing: active > 0 ? '$active aktif' : null,
        ),
        const SizedBox(height: 12),
        ATextField(
          controller: _linkCtrl,
          hint: 'Tempel link di sini…',
          onSubmitted: (_) => _resolve(),
          suffix: AIconButton(
            icon: Icons.paste,
            onPressed: _paste,
            tooltip: 'Tempel',
          ),
        ),
        const SizedBox(height: 8),
        // Petunjuk pintasan: Enter memang memicu pencarian (onSubmitted),
        // tempel sistem memang ada — bukan hiasan. Pintasan tempel hanya
        // ditampilkan di desktop (⌘V di Mac, Ctrl+V di Windows/Linux);
        // di HP tempel lewat tombol tempel.
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const AMutedText('Tempel link apa saja. Tekan '),
            if (isDesktopStyle)
              AKbd(Platform.isMacOS ? '⌘V' : 'Ctrl+V'),
            if (isDesktopStyle) const AMutedText(' atau '),
            const AKbd('Enter'),
            const AMutedText(' untuk mencari link finalnya.'),
          ],
        ),
        const SizedBox(height: 12),
        AButton.primary(
          label: _busy ? 'Mencari…' : 'Cari link final',
          icon: Icons.search,
          busy: _busy,
          onPressed: _busy ? null : _resolve,
        ),
        const SizedBox(height: 16),
        const ASectionTitle('Platform'),
        const SizedBox(height: 8),
        const Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            AChip(label: 'Terabox'),
            AChip(label: 'MEGA'),
            AChip(label: 'YouTube'),
            AChip(label: 'Facebook'),
            AChip(label: 'Instagram'),
            AChip(label: 'Threads'),
            AChip(label: 'X'),
            AChip(label: 'TikTok'),
            AChip(label: 'Dropbox'),
            AChip(label: 'Google Drive'),
            AChip(label: 'MediaFire'),
            AChip(label: 'PixelDrain'),
            AChip(label: 'GoFile'),
            AChip(label: 'Short link'),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFDECEA),
              border: Border.all(color: kHairline),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFF8C1D18)),
              ),
            ),
          ),
        ],
        if (_result != null) ...[
          const SizedBox(height: 16),
          _resultCard(_result!),
        ],
      ],
    );
  }

  Widget _resultCard(ResolveResult r) {
    return ACard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AChip(label: platformLabel(r.platform), selected: true),
                const SizedBox(width: 8),
                if (r.chain.length > 1)
                  AChip(label: '${r.chain.length - 1} lompatan'),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Link final:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SelectableText(r.finalUrl),
            const SizedBox(height: 8),
            Row(
              children: [
                AButton.text(
                  label: 'Salin',
                  icon: Icons.copy,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: r.finalUrl));
                    showAppMessage(context, 'Link final disalin');
                  },
                ),
                AButton.text(
                  label: 'Bagikan',
                  icon: Icons.share,
                  onPressed: () =>
                      Share.share(r.finalUrl, subject: 'FinalLink'),
                ),
              ],
            ),
            if (r.note != null) ...[
              const SizedBox(height: 4),
              Text(r.note!, style: const TextStyle(color: kStatusAmber)),
            ],
            if (r.candidates.isNotEmpty) ...[
              Container(
                height: 1,
                color: kHairline,
                margin: const EdgeInsets.symmetric(vertical: 8),
              ),
              const ASectionTitle('Bisa diunduh'),
              const SizedBox(height: 8),
              for (var i = 0; i < r.candidates.length; i++)
                _candidateTile(i, r.candidates[i]),
            ],
            if (r.needsTeraboxLogin)
              AButton.primary(
                label: 'Isi cookie Terabox di Pengaturan',
                onPressed: () => _goToTab(2),
              ),
          ],
        ),
      ),
    );
  }

  Widget _candidateTile(int i, Candidate c) {
    final busy = _downloading[i] == true;
    final p = _progress[i] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ACard(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${c.quality} · ${c.ext.toUpperCase()}'
                          '${c.size > 0 ? ' · ${formatBytes(c.size)}' : ''}'
                          '${busy ? ' · ${(p * 100).toStringAsFixed(0)}% · $_speed' : ''}',
                          style: const TextStyle(color: kMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (busy)
                    AButton.text(
                      label: 'Batal',
                      onPressed: () => _cancelToken?.cancel(),
                    )
                  else
                    AButton.text(
                      label: 'Unduh',
                      onPressed: () => _download(i, c),
                    ),
                ],
              ),
              if (busy) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: p,
                  color: kAccent,
                  backgroundColor: const Color(0x1F000000),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _historyTab() {
    // Unduhan yang sedang berjalan (dari state unduhan aktif, bukan dari
    // riwayat tersimpan yang hanya berisi unduhan selesai).
    final activeEntries = <int>[];
    if (_result != null) {
      for (final entry in _downloading.entries) {
        if (entry.value) activeEntries.add(entry.key);
      }
    }
    final showActive = _historyFilter != 2 && activeEntries.isNotEmpty;
    final showDone = _historyFilter != 1;
    if (_history.isEmpty && activeEntries.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          AScreenTitle('Riwayat'),
          SizedBox(height: 24),
          Center(child: Text('Belum ada unduhan.')),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const AScreenTitle('Riwayat'),
        const SizedBox(height: 12),
        ASegmented<int>(
          segments: const [(0, 'Semua'), (1, 'Berjalan'), (2, 'Selesai')],
          selected: _historyFilter,
          onChanged: (v) => setState(() => _historyFilter = v),
        ),
        const SizedBox(height: 8),
        // Ringkasan dari data nyata (bukan angka contoh).
        AMutedText(
          '${_history.length + activeEntries.length} item · '
          '${activeEntries.length} berjalan · '
          '${_history.length} selesai · '
          'total ${formatBytes(_history.fold<int>(0, (s, h) => s + h.size))}',
        ),
        if (showActive) ...[
          const SizedBox(height: 16),
          const ASectionTitle('Sedang berjalan'),
          for (final i in activeEntries) _activeTile(i),
        ],
        if (showDone && _history.isNotEmpty) ...[
          const SizedBox(height: 16),
          const ASectionTitle('Selesai'),
          const SizedBox(height: 8),
          for (var i = 0; i < _history.length; i++) _historyTile(i),
        ],
        if (_historyFilter == 1 && activeEntries.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(child: Text('Tidak ada unduhan berjalan.')),
          ),
        if (_historyFilter == 2 &&
            _history.isEmpty &&
            activeEntries.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(child: Text('Belum ada unduhan selesai.')),
          ),
      ],
    );
  }

  /// Kartu unduhan yang sedang berjalan (progress hidup + Batal).
  Widget _activeTile(int i) {
    final c = _result!.candidates[i];
    final p = _progress[i] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ACard(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AButton.text(
                    label: 'Batal',
                    onPressed: () => _cancelToken?.cancel(),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${platformLabel(_result!.platform)} · '
                '${c.size > 0 ? '${formatBytes((c.size * p).round())} / ${formatBytes(c.size)} · ' : ''}'
                '${(p * 100).toStringAsFixed(0)}% · $_speed',
                style: const TextStyle(color: kMuted),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: p,
                color: kAccent,
                backgroundColor: const Color(0x1F000000),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Satu baris riwayat selesai (Bagikan + Hapus).
  Widget _historyTile(int i) {
    final h = _history[i];
    final exists = File(h.path).existsSync();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ACard(
        child: AListTile(
          title: Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            '${h.platform} · ${formatBytes(h.size)} · '
            '${h.date.day}/${h.date.month}/${h.date.year} '
            '${h.date.hour}:${h.date.minute.toString().padLeft(2, '0')}'
            '${exists ? '' : ' · file sudah dihapus'}',
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AIconButton(
                icon: Icons.share,
                onPressed: exists
                    ? () => Share.shareXFiles([XFile(h.path)])
                    : null,
              ),
              AIconButton(
                icon: Icons.delete,
                onPressed: () async {
                  final items = List.of(_history)..removeAt(i);
                  if (exists) {
                    try {
                      await File(h.path).delete();
                    } catch (_) {}
                  }
                  await saveHistory(items);
                  await _reloadHistory();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const AScreenTitle('Pengaturan'),
        const SizedBox(height: 16),
        const ASectionTitle('Kecepatan unduhan'),
        const SizedBox(height: 6),
        const AMutedText(
          'Jumlah koneksi paralel per file (ala MDM: 30–60). File dipecah '
          'jadi segmen dan semua segmen diunduh bareng. Kalau server tidak '
          'mendukung Range, otomatis balik ke 1 koneksi.',
        ),
        const SizedBox(height: 8),
        ASegmented<int>(
          segments: const [
            (8, '8'),
            (16, '16'),
            (32, '32'),
            (48, '48'),
            (60, '60'),
          ],
          selected: _connections,
          onChanged: (v) => setState(() => _connections = v),
        ),
        const SizedBox(height: 16),
        const ASectionTitle('Terabox'),
        const SizedBox(height: 8),
        ACard(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AMutedText(
                  'Terabox menolak daftar file tanpa login. Isi cookie ndus dari '
                  'browser yang sudah login Terabox (sekali saja, tersimpan di HP).',
                ),
                const SizedBox(height: 8),
                ATextField(
                  controller: _ndusCtrl,
                  hint: 'Cookie ndus…',
                  obscure: !_showNdus,
                  suffix: AIconButton(
                    icon: _showNdus ? Icons.visibility_off : Icons.visibility,
                    onPressed: () => setState(() => _showNdus = !_showNdus),
                    tooltip: _showNdus ? 'Sembunyikan' : 'Lihat',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const ASectionTitle(
          'Cobalt (Facebook / Instagram / Threads / X / TikTok)',
        ),
        const SizedBox(height: 8),
        ACard(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AMutedText(
                  'Server pengambil media. Biarkan bawaan kecuali server itu mati.',
                ),
                const SizedBox(height: 8),
                ATextField(
                  controller: _cobaltCtrl,
                  hint: defaultCobaltInstance,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        AButton.primary(
          label: 'Simpan pengaturan',
          icon: Icons.save,
          onPressed: _savePrefs,
        ),
        const SizedBox(height: 24),
        const ASectionTitle('Log debug'),
        const SizedBox(height: 8),
        ACard(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AMutedText(
                  'Catatan langkah pencarian di HP ini — untuk mencari '
                  'kenapa tombol tidak merespons. "Tes koneksi" memeriksa '
                  'apakah app ini bisa keluar internet sama sekali. Log '
                  'hanya tersimpan di RAM dan hilang saat app ditutup.',
                ),
                const SizedBox(height: 8),
                Container(
                  height: 200,
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: kScreenBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      debugLogLines.isEmpty
                          ? '(belum ada log — tekan Cari link final dulu, '
                              'lalu buka halaman ini)'
                          : debugLogLines.join('\n'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AButton.text(
                      label: 'Tes koneksi',
                      icon: Icons.wifi,
                      onPressed: _testConnection,
                    ),
                    AButton.text(
                      label: 'Salin log',
                      icon: Icons.copy,
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: debugLogLines.join('\n')),
                        );
                        showAppMessage(context, 'Log disalin');
                      },
                    ),
                    AButton.text(
                      label: 'Bersihkan',
                      icon: Icons.delete,
                      onPressed: clearDebugLog,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'FinalLink v1.3.2 — Android · iOS · macOS · Windows · Linux.',
        ),
      ],
    );
  }
}
