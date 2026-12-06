import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:macos_ui/macos_ui.dart' as mac;

import 'platform_style.dart';

/// Arah desain v1.3.0 (dipilih Ruslim 2026-12-07): Liquid Glass buat HP,
/// macOS Tahoe buat desktop — keduanya rasa "programmer yang paham
/// desain": latar terang datar, satu aksen biru, kartu putih dengan
/// hairline, tanpa gradien dekoratif, info padat dan jujur.
///
/// Token bersama (dari mockup v2 yang disetujui):
/// - aksen biru sistem #007AFF (aksi utama + status "berjalan" di teks)
/// - latar abu sistem #F2F2F7 (HP) / #F5F5F7 (sidebar desktop)
/// - kartu putih + garis hairline hitam 12% + radius 12
/// - kuning #FF9500 untuk catatan/peringatan.
const Color kAccent = Color(0xFF007AFF);
const Color kScreenBg = Color(0xFFF2F2F7);
const Color kCardBg = Colors.white;
const Color kHairline = Color(0x1F000000);
const Color kMuted = Color(0xFF6B6B70);
const Color kStatusAmber = Color(0xFFFF9500);

/// Cangkang aplikasi per platform: Material (Android), Cupertino (iOS),
/// Mac (macOS), Fluent (Windows), GTK (Linux).
///
/// Semuanya terang sekarang (v1.3.0): tema gelap v1.2.x diganti latar
/// abu sistem + aksen biru, sesuai mockup Liquid Glass / Tahoe v2.
class AdaptiveApp extends StatelessWidget {
  final Widget home;

  const AdaptiveApp({super.key, required this.home});

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.cupertino:
        return CupertinoApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: const CupertinoThemeData(
            brightness: Brightness.light,
            primaryColor: kAccent,
            scaffoldBackgroundColor: kScreenBg,
          ),
          home: home,
        );
      case AppStyle.macos:
        return mac.MacosApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: mac.MacosThemeData.light(),
          home: home,
        );
      case AppStyle.fluent:
        return fluent.FluentApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: fluent.FluentThemeData(
            brightness: Brightness.light,
            accentColor: fluent.Colors.blue,
          ),
          home: home,
        );
      case AppStyle.gtk:
        // Tema GTK/adaptif manual (seed biru + latar abu sistem): paket
        // yaru/adwaita tidak bisa dipakai — keduanya berdiri di atas
        // fork material_ui yang ThemeData-nya tidak cocok dengan
        // MaterialApp Flutter (lihat lib/src/ui/README.md).
        return MaterialApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.light().copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: kAccent,
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: kScreenBg,
          ),
          home: home,
        );
      case AppStyle.material:
        return MaterialApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.light().copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: kAccent,
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: kScreenBg,
          ),
          home: home,
        );
    }
  }
}

/// Tombol utama (isi penuh, lebar penuh) + tombol teks, sesuai bahasa
/// tiap platform.
class AButton {
  static Widget primary({
    required String label,
    IconData? icon,
    required VoidCallback? onPressed,
    bool busy = false,
  }) {
    final spinner = _Spinner.small();
    final Widget button;
    switch (currentStyle) {
      case AppStyle.cupertino:
        button = CupertinoButton.filled(
          onPressed: onPressed,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy) spinner else if (icon != null) Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        );
        break;
      case AppStyle.macos:
        button = mac.PushButton(
          onPressed: onPressed,
          controlSize: mac.ControlSize.large,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                spinner
              else if (icon != null)
                Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(label),
            ],
          ),
        );
        break;
      case AppStyle.fluent:
        button = fluent.FilledButton(
          onPressed: onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                spinner
              else if (icon != null)
                Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(label),
            ],
          ),
        );
        break;
      case AppStyle.material:
      case AppStyle.gtk:
        // Tanpa ikon bila tidak diminta: jangan pakai ikon pengganti
        // (dulu Icons.check — "✓ Batal" jelas salah makna).
        if (icon == null && !busy) {
          button = FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(label),
          );
        } else {
          button = FilledButton.icon(
            onPressed: onPressed,
            icon: busy ? spinner : Icon(icon!),
            label: Text(label),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          );
        }
        break;
    }
    return SizedBox(width: double.infinity, child: button);
  }

  static Widget text({
    required String label,
    IconData? icon,
    required VoidCallback? onPressed,
  }) {
    switch (currentStyle) {
      case AppStyle.cupertino:
        return CupertinoButton(
          onPressed: onPressed,
          padding: EdgeInsets.zero,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) Icon(icon, size: 18),
              const SizedBox(width: 4),
              Text(label),
            ],
          ),
        );
      case AppStyle.macos:
        return mac.PushButton(
          secondary: true,
          onPressed: onPressed,
          controlSize: mac.ControlSize.regular,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) Icon(icon, size: 16),
              if (icon != null) const SizedBox(width: 4),
              Text(label),
            ],
          ),
        );
      case AppStyle.fluent:
        return fluent.Button(
          onPressed: onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) Icon(icon, size: 18),
              const SizedBox(width: 6),
              Text(label),
            ],
          ),
        );
      case AppStyle.material:
      case AppStyle.gtk:
        // Teks polos bila tidak ada ikon (dulu Icons.check — "✓ Batal").
        if (icon == null) {
          return TextButton(onPressed: onPressed, child: Text(label));
        }
        return TextButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
        );
    }
  }
}

/// Tombol ikon kecil (tempel, unduh, hapus, bagikan).
class AIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  const AIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.cupertino:
        return CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          child: Icon(icon, size: 22),
        );
      case AppStyle.macos:
        return mac.MacosIconButton(
          icon: mac.MacosIcon(icon),
          onPressed: onPressed,
        );
      case AppStyle.fluent:
        return fluent.IconButton(icon: Icon(icon), onPressed: onPressed);
      case AppStyle.material:
      case AppStyle.gtk:
        return IconButton(
          icon: Icon(icon),
          onPressed: onPressed,
          tooltip: tooltip,
        );
    }
  }
}

/// Kolom teks (link, cookie ndus, alamat Cobalt): putih + hairline.
class ATextField extends StatelessWidget {
  final TextEditingController controller;
  final String? hint;
  final bool obscure;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  const ATextField({
    super.key,
    required this.controller,
    this.hint,
    this.obscure = false,
    this.onSubmitted,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.cupertino:
        return CupertinoTextField(
          controller: controller,
          placeholder: hint,
          obscureText: obscure,
          onSubmitted: onSubmitted,
          decoration: BoxDecoration(
            color: kCardBg,
            border: Border.all(color: kHairline),
            borderRadius: BorderRadius.circular(10),
          ),
          suffix: suffix == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: suffix,
                ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        );
      case AppStyle.macos:
        return Row(
          children: [
            Expanded(
              child: mac.MacosTextField(
                controller: controller,
                placeholder: hint,
                obscureText: obscure,
                onSubmitted: onSubmitted,
              ),
            ),
            if (suffix != null) ...[
              const SizedBox(width: 8),
              suffix!,
            ],
          ],
        );
      case AppStyle.fluent:
        return fluent.TextBox(
          controller: controller,
          placeholder: hint,
          obscureText: obscure,
          onSubmitted: onSubmitted,
          suffix: suffix,
        );
      case AppStyle.material:
      case AppStyle.gtk:
        return TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: kCardBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kHairline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kHairline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kAccent, width: 1.5),
            ),
            suffixIcon: suffix,
          ),
          obscureText: obscure,
          onSubmitted: onSubmitted,
        );
    }
  }
}

/// Kartu konten (kartu hasil, kartu kandidat, kartu riwayat): putih +
/// hairline, tanpa bayangan — sesuai mockup v2.
class ACard extends StatelessWidget {
  final Widget child;

  const ACard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.fluent:
        return fluent.Card(
          backgroundColor: kCardBg,
          borderColor: kHairline,
          borderRadius: BorderRadius.circular(12),
          padding: EdgeInsets.zero,
          child: child,
        );
      case AppStyle.material:
      case AppStyle.gtk:
        return Card(
          color: kCardBg,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: kHairline),
          ),
          child: child,
        );
      case AppStyle.cupertino:
      case AppStyle.macos:
        return Container(
          decoration: BoxDecoration(
            color: kCardBg,
            border: Border.all(color: kHairline),
            borderRadius: BorderRadius.circular(12),
          ),
          child: child,
        );
    }
  }
}

/// Satu baris daftar (kandidat unduhan, item riwayat).
class AListTile extends StatelessWidget {
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const AListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.cupertino:
        return CupertinoListTile(
          title: title,
          subtitle: subtitle,
          trailing: trailing,
          onTap: onTap,
        );
      case AppStyle.macos:
        // macOS: baris kustom (tanpa ListTile Material).
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle(
                      style: const TextStyle(fontSize: 15),
                      child: title,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      DefaultTextStyle(
                        style: const TextStyle(fontSize: 13, color: kMuted),
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        );
      case AppStyle.fluent:
        return fluent.ListTile(
          title: title,
          subtitle: subtitle,
          trailing: trailing,
          onPressed: onTap,
        );
      case AppStyle.material:
      case AppStyle.gtk:
        return ListTile(
          title: title,
          subtitle: subtitle,
          trailing: trailing,
          onTap: onTap,
        );
    }
  }
}

/// Pilihan tersegmentasi (jumlah koneksi 8/16/32/48/60, filter riwayat).
class ASegmented<T extends Object> extends StatelessWidget {
  final List<(T value, String label)> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  const ASegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.cupertino:
        return CupertinoSegmentedControl<T>(
          children: {for (final s in segments) s.$1: Text(s.$2)},
          groupValue: selected,
          onValueChanged: onChanged,
        );
      case AppStyle.macos:
        return _MacosSegmented<T>(
          segments: segments,
          selected: selected,
          onChanged: onChanged,
        );
      case AppStyle.fluent:
        return Row(
          children: [
            for (final s in segments)
              Expanded(
                child: fluent.ToggleButton(
                  checked: s.$1 == selected,
                  onChanged: (_) => onChanged(s.$1),
                  child: Center(child: Text(s.$2)),
                ),
              ),
          ],
        );
      case AppStyle.material:
      case AppStyle.gtk:
        return SegmentedButton<T>(
          segments: [
            for (final s in segments)
              ButtonSegment(value: s.$1, label: Text(s.$2)),
          ],
          selected: {selected},
          onSelectionChanged: (v) => onChanged(v.first),
        );
    }
  }
}

/// Pembungkus MacosSegmentedControl: kontroler tab harus hidup selama
/// widget ada (dibuat sekali di initState, disinkronkan di didUpdateWidget).
class _MacosSegmented<T extends Object> extends StatefulWidget {
  final List<(T value, String label)> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  const _MacosSegmented({
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  @override
  State<_MacosSegmented<T>> createState() => _MacosSegmentedState<T>();
}

class _MacosSegmentedState<T extends Object>
    extends State<_MacosSegmented<T>> {
  late final mac.MacosTabController _controller;

  int _indexOf(T value) {
    final i = widget.segments.indexWhere((s) => s.$1 == value);
    return i < 0 ? 0 : i;
  }

  @override
  void initState() {
    super.initState();
    _controller = mac.MacosTabController(
      initialIndex: _indexOf(widget.selected),
      length: widget.segments.length,
    );
    _controller.addListener(() {
      final value = widget.segments[_controller.index].$1;
      if (value != widget.selected) widget.onChanged(value);
    });
  }

  @override
  void didUpdateWidget(covariant _MacosSegmented<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final i = _indexOf(widget.selected);
    if (_controller.index != i) _controller.index = i;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return mac.MacosSegmentedControl(
      controller: _controller,
      tabs: [for (final s in widget.segments) mac.MacosTab(label: s.$2)],
    );
  }
}

/// Label kecil (Terabox, MEGA, YouTube, ...): pil netral; `selected`
/// (mis. platform hasil resolve) diisi biru aksen.
class AChip extends StatelessWidget {
  final String label;
  final bool selected;

  const AChip({super.key, required this.label, this.selected = false});

  @override
  Widget build(BuildContext context) {
    if (selected) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: kAccent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.white),
        ),
      );
    }
    switch (currentStyle) {
      case AppStyle.material:
      case AppStyle.gtk:
        return Chip(
          label: Text(label),
          backgroundColor: kCardBg,
          side: const BorderSide(color: kHairline),
        );
      case AppStyle.cupertino:
      case AppStyle.macos:
      case AppStyle.fluent:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: kCardBg,
            border: Border.all(color: kHairline),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(label, style: const TextStyle(fontSize: 13)),
        );
    }
  }
}

/// Label seksi kecil huruf kapital (PLATFORM, HASIL, SEDANG BERJALAN).
class ASectionTitle extends StatelessWidget {
  final String text;

  const ASectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: Color(0xFF8E8E93),
        letterSpacing: 0.6,
      ),
    );
  }
}

/// Judul layar besar-tegas ala mockup v2 ("Unduh", "Riwayat").
class AScreenTitle extends StatelessWidget {
  final String text;
  final String? trailing;

  const AScreenTitle(this.text, {this.trailing, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
        ),
        if (trailing != null)
          Text(trailing!, style: const TextStyle(color: kMuted)),
      ],
    );
  }
}

class AMutedText extends StatelessWidget {
  final String text;

  const AMutedText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: kMuted));
  }
}

/// Tombol keyboard ala mockup v2 (⌘V, Enter) — penanda perilaku yang
/// memang ada (tempel sistem + Enter untuk mencari).
class AKbd extends StatelessWidget {
  final String label;

  const AKbd(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: kCardBg,
        border: Border.all(color: kHairline),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, color: kMuted),
      ),
    );
  }
}

/// Spinner kecil di dalam tombol saat sibuk.
class _Spinner extends StatelessWidget {
  const _Spinner.small();

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.cupertino:
        return const CupertinoActivityIndicator(radius: 8);
      case AppStyle.macos:
        return const mac.ProgressCircle(radius: 8);
      case AppStyle.fluent:
        return const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case AppStyle.material:
      case AppStyle.gtk:
        return const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        );
    }
  }
}

/// Pesan singkat: SnackBar di Material/GTK, toast melayang di
/// Cupertino/macOS/Fluent (ketiganya tidak punya SnackBar).
void showAppMessage(BuildContext context, String text) {
  final style = currentStyle;
  if (style == AppStyle.material || style == AppStyle.gtk) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
    return;
  }
  final overlay = Overlay.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned(
      left: 24,
      right: 24,
      bottom: 32,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(text, style: const TextStyle(color: Colors.white)),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Future.delayed(const Duration(milliseconds: 2500), entry.remove);
}
