import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:navilo/main.dart';

class FakeScanner extends MobileScannerPlatform {
  MobileScannerErrorCode? failure;
  TorchState torch = TorchState.off;
  int starts = 0;
  final barcodes = StreamController<BarcodeCapture?>.broadcast();
  final torchStates = StreamController<TorchState>.broadcast();

  @override
  Stream<BarcodeCapture?> get barcodesStream => barcodes.stream;
  @override
  Stream<TorchState> get torchStateStream => torchStates.stream;
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Widget buildCameraView() => const SizedBox();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    starts++;
    final code = failure;
    if (code != null) throw MobileScannerException(errorCode: code);
    return MobileScannerViewAttributes(
        cameraDirection: CameraFacing.back,
        currentTorchMode: torch,
        size: const Size(640, 480));
  }

  @override
  Future<void> toggleTorch() async {
    torch = torch == TorchState.on ? TorchState.off : TorchState.on;
    torchStates.add(torch);
  }

  @override
  Future<void> updateScanWindow(Rect? window) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

void main() {
  late FakeScanner scanner;
  String? result;

  setUp(() {
    MobileScannerController.resetPlatformSessionOwner();
    scanner = FakeScanner();
    MobileScannerPlatform.instance = scanner;
    result = null;
  });

  Future<void> open(WidgetTester tester, {bool english = false}) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<String>(
                      MaterialPageRoute(
                          builder: (_) =>
                              BarcodeScannerPage(english: english)));
                },
                child: const Text('open')))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  BarcodeCapture capture(String code) =>
      BarcodeCapture(barcodes: [Barcode(rawValue: code)]);

  testWidgets('denied permission explains, retries and recovers',
      (tester) async {
    scanner.failure = MobileScannerErrorCode.permissionDenied;
    await open(tester);

    expect(find.text('Kamera izni verilmedi'), findsOneWidget);
    expect(find.text('Barkodu elle yaz'), findsOneWidget);
    expect(find.byTooltip('Feneri aç'), findsNothing);

    scanner.failure = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();

    expect(scanner.starts, 2);
    expect(find.text('Kamera izni verilmedi'), findsNothing);
    expect(find.byTooltip('Feneri aç'), findsOneWidget);
  });

  testWidgets('other camera errors are explained in English', (tester) async {
    scanner.failure = MobileScannerErrorCode.genericError;
    await open(tester, english: true);

    expect(find.text('Could not open the camera'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Type the barcode'), findsOneWidget);
  });

  testWidgets('manual entry rejects a wrong check digit', (tester) async {
    scanner.failure = MobileScannerErrorCode.permissionDenied;
    await open(tester);
    await tester.tap(find.text('Barkodu elle yaz'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '4006381333932');
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Geçersiz barkod'), findsOneWidget);
    expect(result, isNull);

    await tester.enterText(find.byType(TextField), '4006381333931');
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect(result, '4006381333931');
    expect(find.byType(BarcodeScannerPage), findsNothing);
  });

  testWidgets('an invalid reading keeps scanning', (tester) async {
    await open(tester);

    scanner.barcodes.add(capture('4006381333932'));
    await tester.pumpAndSettle();
    expect(find.byType(BarcodeScannerPage), findsOneWidget);

    scanner.barcodes.add(capture('4006381333931'));
    await tester.pumpAndSettle();
    expect(result, '4006381333931');
    expect(find.byType(BarcodeScannerPage), findsNothing);
  });

  testWidgets('torch button toggles and hides without a torch', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Feneri aç'));
    await tester.pumpAndSettle();
    expect(scanner.torch, TorchState.on);
    expect(find.byTooltip('Feneri kapat'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    scanner.torch = TorchState.unavailable;
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(IconButton), findsOneWidget); // only the back button
  });
}
