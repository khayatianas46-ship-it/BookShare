import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../utils/i18n.dart';

/// Scanner de QR code et de code-barres. Renvoie le code lu. La saisie à la
/// main reste possible si la caméra n'est pas disponible.
class ScanPage extends StatefulWidget {
  final String title;
  const ScanPage({super.key, this.title = 'Scanner un livre'});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _controller = MobileScannerController();
  final _manual = TextEditingController();
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    _manual.dispose();
    super.dispose();
  }

  void _finish(String? code) {
    if (_done || code == null || code.trim().isEmpty) return;
    _done = true;
    Navigator.pop(context, code.trim());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr(widget.title))),
        body: Column(
          children: [
            Expanded(
              child: MobileScanner(
                controller: _controller,
                onDetect: (capture) {
                  for (final barcode in capture.barcodes) {
                    _finish(barcode.rawValue);
                  }
                },
                errorBuilder: (context, error, child) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr('Caméra indisponible. Autorise son accès ou saisis le code ci-dessous.'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _manual,
                        decoration: InputDecoration(
                          hintText: tr('ISBN ou code du livre'),
                        ),
                        onSubmitted: _finish,
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () => _finish(_manual.text),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
