import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'i18n.dart';
import 'main.dart';

const String kofiUrl = 'https://ko-fi.com/martinfilip';

/// QR kód s adresou [kofiUrl], řádek po řádku (vygenerováno, neměnit ručně).
const List<String> _qr = [
  '1111111001111010101111111',
  '1000001000001110101000001',
  '1011101001001011101011101',
  '1011101010100101101011101',
  '1011101010010100101011101',
  '1000001001100010101000001',
  '1111111010101010101111111',
  '0000000001001011100000000',
  '1100011101111110000011000',
  '1000010010110011000111110',
  '1011001101001001110111011',
  '0101110010100011010011001',
  '0101001001101001111100001',
  '1001010101110011100100010',
  '1001101100000101010111011',
  '1001100100101011011101101',
  '1001001011111110111110100',
  '0000000010010010100010000',
  '1111111010111100101010001',
  '1000001010110000100010011',
  '1011101001101111111110110',
  '1011101000110111111000011',
  '1011101001101001100001101',
  '1000001010110010111110001',
  '1111111010101000110001001',
];

const Color _amber = Color(0xFFFFB21E);
const Color _ink = Color(0xFF101318);

Future<void> openKofi(BuildContext context) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(kofiUrl), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) {
    await Clipboard.setData(const ClipboardData(text: kofiUrl));
    if (context.mounted) {
      showToast(context, t('Odkaz na Ko-fi je zkopírovaný', 'Ko-fi link copied'));
    }
  }
}

/// Karta podpory: klepnutí kamkoli, i na QR kód, otevře Ko-fi.
class KofiCard extends StatelessWidget {
  const KofiCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: t('Podpořit na Ko-fi', 'Support on Ko-fi'),
      child: Material(
        color: const Color(0xFF161B26),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openKofi(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Tenhle projekt běží na kafe', 'This project runs on coffee'),
                            style: const TextStyle(
                                color: _amber, fontSize: 19, height: 1.2, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t('Je zadarmo pro všechny. Udělal ti radost? Kup mi jedno.',
                                'Free for everyone. If it gave you a great picture, buy me one.'),
                            style: const TextStyle(color: Color(0xFFC5D2E0), fontSize: 13, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Container(
                      width: 112,
                      height: 112,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Colors.white, borderRadius: BorderRadius.circular(8)),
                      child: const CustomPaint(painter: _QrPainter()),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration:
                      BoxDecoration(color: _amber, borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    children: [
                      const Icon(Icons.coffee, color: _ink, size: 20),
                      const SizedBox(width: 8),
                      Text(t('Podpoř mě', 'Support Me'),
                          style: const TextStyle(
                              color: _ink, fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('ko-fi.com/martinfilip',
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: _ink, fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      const Icon(Icons.chevron_right, color: _ink, size: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / _qr.length;
    final p = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var y = 0; y < _qr.length; y++) {
      for (var x = 0; x < _qr.length; x++) {
        if (_qr[y][x] == '1') {
          canvas.drawRect(Rect.fromLTRB(x * s, y * s, (x + 1) * s, (y + 1) * s), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
