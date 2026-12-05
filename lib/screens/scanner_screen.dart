import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventory_scanner/services/scanner_service.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:inventory_scanner/models/product.dart';
import 'package:inventory_scanner/screens/add_edit_product_screen.dart';
import 'package:inventory_scanner/screens/product_details_screen.dart';
import 'package:inventory_scanner/services/inventory_service.dart';
import 'package:inventory_scanner/utils/app_theme.dart';
import 'package:inventory_scanner/utils/helpers.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  final InventoryService _service = InventoryService.instance;

  bool _busy = false;
  bool _stoppedByLifecycle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  // Stop the camera when the app goes to the background and
  // start it again when the user comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _stoppedByLifecycle = true;
      _stopCamera();
    } else if (state == AppLifecycleState.resumed && _stoppedByLifecycle) {
      _stoppedByLifecycle = false;
      if (!_busy) _startCamera();
    }
  }

  Future<void> _startCamera() async {
    try {
      await _controller.start();
    } catch (_) {
      // If the camera cannot start, the error screen is shown by the scanner.
    }
  }

  Future<void> _stopCamera() async {
    try {
      await _controller.stop();
    } catch (_) {
      // Stopping an already stopped camera is harmless.
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy || capture.barcodes.isEmpty) return;
    _processScan(capture.barcodes.first.rawValue);
  }

  /// Handles text from the camera or from manual entry.
  Future<void> _processScan(String? raw) async {
    if (_busy) return;
    _busy = true;

    try {
      final result = ScannerService.parse(raw);

      if (!result.isValid) {
        HapticFeedback.heavyImpact();
        showAppSnackBar(context, result.reason, isError: true);
        // Short pause so the same bad code is not processed again at once.
        await Future.delayed(const Duration(seconds: 2));
        return;
      }

      HapticFeedback.mediumImpact();
      await _stopCamera();

      final product = await _service.findByProductId(result.productId);
      if (!mounted) return;

      if (product != null) {
        await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(product: product),
          ),
        );
      } else {
        await _showNotFound(result.productId);
      }

      if (mounted) await _startCamera();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, InventoryService.friendlyError(e),
            isError: true);
        await _startCamera();
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _showNotFound(String productId) async {
    final addIt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Product not found'),
        content: Text(
          'No product with ID "$productId" exists in your inventory.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Scan again'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Add product'),
          ),
        ],
      ),
    );

    if (addIt == true && mounted) {
      await Navigator.push<Product>(
        context,
        MaterialPageRoute(
          builder: (_) => AddEditProductScreen(initialProductId: productId),
        ),
      );
    }
  }

  Future<void> _enterManually() async {
    if (_busy) return;
    _busy = true;
    await _stopCamera();

    if (!mounted) return;
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualEntryDialog(),
    );

    _busy = false;
    if (!mounted) return;

    if (text == null) {
      await _startCamera();
      return;
    }
    await _processScan(text);
  }

  Widget _buildError(BuildContext context, MobileScannerException error) {
    final bool denied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;

    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied ? Icons.no_photography_outlined : Icons.error_outline,
              size: 64,
              color: Colors.white70,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              denied ? 'Camera permission needed' : 'Camera unavailable',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              denied
                  ? 'Allow camera access to scan QR codes. If you chose '
                      '"Don\'t ask again", open your phone Settings > Apps > '
                      'Inventory Scanner > Permissions and turn on Camera. '
                      'You can also enter the product ID manually.'
                  : 'The camera could not be started. Try again, or enter '
                      'the product ID manually.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _startCamera,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final bool torchOn = state.torchState == TorchState.on;
              final bool torchAvailable =
                  state.torchState != TorchState.unavailable;
              return IconButton(
                tooltip: 'Flashlight',
                icon: Icon(torchOn ? Icons.flash_on : Icons.flash_off),
                onPressed: torchAvailable ? () => _controller.toggleTorch() : null,
              );
            },
          ),
          IconButton(
            tooltip: 'Switch camera',
            icon: const Icon(Icons.cameraswitch_outlined),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: _buildError,
          ),
          // Scan frame
          IgnorePointer(
            child: Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.lg,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Point the camera at a product QR code',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: _enterManually,
                    icon: const Icon(Icons.keyboard_alt_outlined),
                    label: const Text('Enter product ID manually'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog for typing a product ID when scanning is not possible.
class _ManualEntryDialog extends StatefulWidget {
  const _ManualEntryDialog();

  @override
  State<_ManualEntryDialog> createState() => _ManualEntryDialogState();
}

class _ManualEntryDialogState extends State<_ManualEntryDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Enter a product ID');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter product ID'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          labelText: 'Product ID',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text('Find product'),
        ),
      ],
    );
  }
}