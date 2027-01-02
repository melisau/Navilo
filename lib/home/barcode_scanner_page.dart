part of '../main.dart';

class BarcodeScannerPage extends StatefulWidget {
  final bool english;
  const BarcodeScannerPage({super.key, this.english = false});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage>
    with WidgetsBindingObserver {
  // The page owns the controller (for torch and retry), so it also has to
  // handle the app lifecycle: MobileScanner only does that for its own one.
  // Started after the first frame: starting it while MobileScanner is being
  // built would rebuild the torch button and the hint in the middle of a build.
  final controller = MobileScannerController(autoStart: false);
  bool handled = false;

  String _t(String tr, String en) => widget.english ? en : tr;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startCamera();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Without permission only the retry button restarts the camera.
    if (!controller.value.hasCameraPermission) return;
    if (state == AppLifecycleState.inactive) {
      controller.stop();
    } else if (state == AppLifecycleState.resumed) {
      _startCamera();
    }
  }

  void _startCamera() {
    if (!controller.value.isStarting) controller.start();
  }

  void _onDetect(BarcodeCapture capture) {
    // While the manual entry dialog is open a pop would close it instead.
    if (handled || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    for (final item in capture.barcodes) {
      final code = item.rawValue;
      if (code != null && isValidGtin(code)) {
        _finish(code);
        return;
      }
    }
  }

  void _finish(String code) {
    handled = true;
    HapticFeedback.selectionClick();
    Navigator.of(context).pop(code);
  }

  Future<void> _enterManually() async {
    final code = await showDialog<String>(
        context: context,
        builder: (_) => _ManualBarcodeDialog(english: widget.english));
    if (!mounted || code == null || handled) return;
    _finish(code);
  }

  Widget _cameraError(BuildContext context, MobileScannerException error) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.no_photography_outlined, size: 48),
          const SizedBox(height: 16),
          Text(
              denied
                  ? _t('Kamera izni verilmedi', 'Camera permission denied')
                  : _t('Kamera açılamadı', 'Could not open the camera'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
              denied
                  ? _t(
                      'Barkod okutmak için telefon ayarlarından Navilo uygulamasına kamera izni ver, sonra tekrar dene. İstersen barkodu elle de yazabilirsin.',
                      'To scan barcodes, allow camera access for Navilo in your phone settings, then try again. You can also type the barcode.')
                  : _t(
                      'Kamerayı kullanan başka bir uygulama varsa kapatıp tekrar dene. İstersen barkodu elle de yazabilirsin.',
                      'Close any other app using the camera and try again. You can also type the barcode.'),
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: _startCamera,
              child: Text(_t('Tekrar dene', 'Try again'))),
          const SizedBox(height: 8),
          OutlinedButton(
              onPressed: _enterManually,
              child: Text(_t('Barkodu elle yaz', 'Type the barcode'))),
        ]),
      ),
    );
  }

  Widget _torchButton() => ValueListenableBuilder<MobileScannerState>(
        valueListenable: controller,
        builder: (context, state, _) {
          if (!state.isRunning || state.torchState == TorchState.unavailable) {
            return const SizedBox.shrink();
          }
          final on = state.torchState == TorchState.on;
          return IconButton(
              tooltip: on
                  ? _t('Feneri kapat', 'Turn torch off')
                  : _t('Feneri aç', 'Turn torch on'),
              icon: Icon(on ? Icons.flash_on : Icons.flash_off),
              onPressed: controller.toggleTorch);
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(_t('Barkod okut', 'Scan barcode')),
            actions: [_torchButton()]),
        body: Column(children: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: controller,
            builder: (context, state, _) => state.error != null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                        _t('Barkodu kamera görüntüsüne al. Otomatik olarak okunacak.',
                            'Place the barcode in the camera view. It will be read automatically.'),
                        style: const TextStyle(fontSize: 17))),
          ),
          Expanded(
              child: MobileScanner(
                  controller: controller,
                  onDetect: _onDetect,
                  errorBuilder: _cameraError))
        ]),
      );
}

class _ManualBarcodeDialog extends StatefulWidget {
  final bool english;
  const _ManualBarcodeDialog({required this.english});

  @override
  State<_ManualBarcodeDialog> createState() => _ManualBarcodeDialogState();
}

class _ManualBarcodeDialogState extends State<_ManualBarcodeDialog> {
  final input = TextEditingController();
  bool invalid = false;

  String _t(String tr, String en) => widget.english ? en : tr;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void _submit() {
    if (isValidGtin(input.text)) {
      Navigator.of(context).pop(input.text);
    } else {
      setState(() => invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(_t('Barkodu elle yaz', 'Type the barcode')),
        content: TextField(
          controller: input,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(14),
          ],
          decoration: InputDecoration(
              labelText: _t('Barkod numarası', 'Barcode number'),
              errorMaxLines: 3,
              errorText: invalid
                  ? _t(
                      'Geçersiz barkod. Çizgilerin altındaki rakamları kontrol et.',
                      'Invalid barcode. Check the digits under the bars.')
                  : null),
          onChanged: (_) {
            if (invalid) setState(() => invalid = false);
          },
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(_t('Vazgeç', 'Cancel'))),
          FilledButton(onPressed: _submit, child: Text(_t('Tamam', 'OK'))),
        ],
      );
}
