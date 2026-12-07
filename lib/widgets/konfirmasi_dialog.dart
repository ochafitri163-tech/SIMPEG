import 'package:flutter/material.dart';
import 'glass_ui.dart';

/// Pop-up dialog konfirmasi serbaguna bergaya glassmorphism untuk setiap aksi
/// keputusan: Terima, Tolak, Tinjau Kembali, Alihkan, Teruskan, Submit, dll.
Future<bool> showKonfirmasiDialog({
  required BuildContext context,
  required String judul,
  required String pesan,
  required String labelKonfirmasi,
  Color warnaKonfirmasi = const Color(0xFF0D2C6E),
  IconData iconHeader = Icons.help_outline_rounded,
}) async {
  final result = await showGlassDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final textPrimary =
          isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1E293B);
      final textSecondary =
          isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

      return GlassDialogSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: warnaKonfirmasi.withValues(
                      alpha: isDark ? 0.22 : 0.12,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: warnaKonfirmasi.withValues(
                        alpha: isDark ? 0.36 : 0.22,
                      ),
                    ),
                  ),
                  child: Icon(iconHeader, color: warnaKonfirmasi, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    judul,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  pesan,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF475569),
                    side: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.22)
                          : const Color(0xFF94A3B8).withValues(alpha: 0.55),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Batal',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  icon: Icon(iconHeader, size: 16),
                  label: Text(
                    labelKonfirmasi,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: warnaKonfirmasi,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
  return result ?? false;
}

class OnWidgetDispose extends StatefulWidget {
  final VoidCallback onDispose;
  final Widget child;

  const OnWidgetDispose({
    super.key,
    required this.onDispose,
    required this.child,
  });

  @override
  State<OnWidgetDispose> createState() => _OnWidgetDisposeState();
}

class _OnWidgetDisposeState extends State<OnWidgetDispose> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class CatatanResult {
  final bool isConfirmed;
  final String? text;
  const CatatanResult({required this.isConfirmed, this.text});
}

/// Dialog input catatan (opsional / wajib) bergaya glassmorphism yang aman
/// membedakan antara tombol 'Batal' dan 'Konfirmasi'.
Future<CatatanResult> showDialogCatatan({
  required BuildContext context,
  required String judul,
  String hint = 'Tambahkan catatan (opsional)...',
  bool wajib = false,
  String labelTombol = 'Konfirmasi',
  Color warnaTombol = const Color(0xFF0D2C6E),
}) async {
  final controller = TextEditingController();
  String? errorText;
  final res = await showGlassDialog<CatatanResult>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return OnWidgetDispose(
        onDispose: controller.dispose,
        child: StatefulBuilder(
          builder: (ctx, setDialogState) {
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final textPrimary =
                isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1E293B);
            final hintColor =
                isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
            final borderColor = isDark
                ? Colors.white.withValues(alpha: 0.16)
                : const Color(0xFF0284C7).withValues(alpha: 0.22);

            return GlassDialogSurface(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: warnaTombol.withValues(
                            alpha: isDark ? 0.22 : 0.12,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: warnaTombol.withValues(
                              alpha: isDark ? 0.36 : 0.22,
                            ),
                          ),
                        ),
                        child: Icon(
                          Icons.edit_note_rounded,
                          color: warnaTombol,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          judul,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: SingleChildScrollView(
                      child: TextField(
                        controller: controller,
                        maxLines: 4,
                        style: TextStyle(fontSize: 13.5, color: textPrimary),
                        onChanged: (_) {
                          if (errorText != null) {
                            setDialogState(() => errorText = null);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: hint,
                          hintStyle: TextStyle(fontSize: 13, color: hintColor),
                          errorText: errorText,
                          filled: true,
                          fillColor: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.72),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                BorderSide(color: warnaTombol, width: 1.4),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(ctx)
                            .pop(const CatatanResult(isConfirmed: false)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                          side: BorderSide(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.22)
                                : const Color(0xFF94A3B8)
                                    .withValues(alpha: 0.55),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Batal',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: warnaTombol,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          final text = controller.text.trim();
                          if (wajib && text.isEmpty) {
                            setDialogState(() {
                              errorText = 'Alasan / catatan wajib diisi.';
                            });
                            return;
                          }
                          Navigator.of(ctx).pop(
                            CatatanResult(
                              isConfirmed: true,
                              text: text.isEmpty ? null : text,
                            ),
                          );
                        },
                        child: Text(
                          labelTombol,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
  return res ?? const CatatanResult(isConfirmed: false);
}

