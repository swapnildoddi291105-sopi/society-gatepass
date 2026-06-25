import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/theme/app_colors.dart';

/// A full-screen QR/barcode scanner overlay that invokes [onCodeDetected]
/// with the raw string payload and auto-pops.
///
/// Usage (from guard terminal):
/// ```dart
/// final code = await Navigator.push(
///   context,
///   MaterialPageRoute(builder: (_) => const QrScannerOverlay()),
/// );
/// ```
class QrScannerOverlay extends StatefulWidget {
  const QrScannerOverlay({super.key});

  @override
  State<QrScannerOverlay> createState() => _QrScannerOverlayState();
}

class _QrScannerOverlayState extends State<QrScannerOverlay> {
  MobileScannerController? _controller;
  StreamSubscription? _sub;
  bool _detected = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
    _sub = _controller!.barcodes.listen((BarcodeCapture capture) {
      if (_detected || capture.barcodes.isEmpty) return;
      final code = capture.barcodes.first.rawValue;
      if (code == null || code.isEmpty) return;
      _detected = true;
      _sub?.cancel();
      if (mounted) Navigator.of(context).pop(code);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller?.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Camera feed fills the entire screen.
          MobileScanner(controller: _controller!),

          // Scan-window cutout overlay.
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.primary,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Center(
                child: Text(
                  'Align QR here',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),

          // Bottom hint.
          const Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Text(
              'Scanner will detect the pass code automatically',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
