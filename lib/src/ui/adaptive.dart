import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:macos_ui/macos_ui.dart' as mac;

import 'platform_style.dart';

/// Cangkang aplikasi per platform: Material (Android), Cupertino (iOS),
/// Mac (macOS), Fluent (Windows), GTK (Linux).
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
            brightness: Brightness.dark,
            primaryColor: Color(0xFF0D9488),
          ),
          home: home,
        );
      case AppStyle.macos:
        return mac.MacosApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: mac.MacosThemeData.dark(),
          home: home,
        );
      case AppStyle.fluent:
        return fluent.FluentApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: fluent.FluentThemeData(brightness: Brightness.dark),
          home: home,
        );
      case AppStyle.gtk:
        // Tema GTK/adaptif manual (oranye Ubuntu + abu Adwaita): paket
        // yaru/adwaita tidak bisa dipakai — keduanya berdiri di atas
        // fork material_ui yang ThemeData-nya tidak cocok dengan
        // MaterialApp Flutter (lihat lib/src/ui/README.md).
        return MaterialApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFE95420),
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF2E2E2E),
          ),
          home: home,
        );
      case AppStyle.material:
        return MaterialApp(
          title: 'FinalLink',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
              brightness: Brightness.dark,
            ),
          ),
          home: home,
        );
    }
  }
}

/// Tombol utama (isi penuh) + tombol teks, sesuai bahasa tiap platform.
class AButton {
  static Widget primary({
    required String label,
    IconData? icon,
    required VoidCallback? onPressed,
    bool busy = false,
  }) {
    final spinner = _Spinner.small();
    switch (currentStyle) {
      case AppStyle.cupertino:
        return CupertinoButton.filled(
          onPressed: onPressed,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy) spinner else if (icon != null) Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(label),
            ],
          ),
        );
      case AppStyle.macos:
        return mac.PushButton(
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
      case AppStyle.fluent:
        return fluent.FilledButton(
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
      case AppStyle.material:
      case AppStyle.gtk:
        return FilledButton.icon(
          onPressed: onPressed,
          icon: busy ? spinner : Icon(icon ?? Icons.check),
          label: Text(label),
        );
    }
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
        return TextButton.icon(
          onPressed: onPressed,
          icon: Icon(icon ?? Icons.check),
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

/// Kolom teks (link, cookie ndus, alamat Cobalt).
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
          suffix: suffix == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: suffix,
                ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            border: const OutlineInputBorder(),
            suffixIcon: suffix,
          ),
          obscureText: obscure,
          onSubmitted: onSubmitted,
        );
    }
  }
}

/// Kartu konten (kartu hasil, kartu kandidat, kartu riwayat).
class ACard extends StatelessWidget {
  final Widget child;

  const ACard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.cupertino:
        return Container(
          decoration: BoxDecoration(
            color: CupertinoColors.secondarySystemBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: child,
        );
      case AppStyle.macos:
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF3A3A3C),
            borderRadius: BorderRadius.circular(10),
          ),
          child: child,
        );
      case AppStyle.fluent:
        return fluent.Card(child: child);
      case AppStyle.material:
      case AppStyle.gtk:
        return Card(child: child);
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
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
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

/// Pilihan tersegmentasi (jumlah koneksi 8/16/32/48/60).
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

/// Label kecil (Terabox, MEGA, YouTube, ...).
class AChip extends StatelessWidget {
  final String label;

  const AChip({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    switch (currentStyle) {
      case AppStyle.material:
      case AppStyle.gtk:
        return Chip(label: Text(label));
      case AppStyle.cupertino:
      case AppStyle.macos:
      case AppStyle.fluent:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey5,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(label, style: const TextStyle(fontSize: 13)),
        );
    }
  }
}

/// Judul seksi + teks penjelasan (sama di semua platform, tema gelap).
class ASectionTitle extends StatelessWidget {
  final String text;

  const ASectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }
}

class AMutedText extends StatelessWidget {
  final String text;

  const AMutedText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: Colors.white70));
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
