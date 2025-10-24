
import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

void main() {
  runApp(const MyApp());
}

final GoRouter _router = GoRouter(
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (BuildContext context, GoRouterState state) {
        return const MyHomePage();
      },
      routes: <RouteBase>[
        GoRoute(
          path: 'scanner',
          builder: (BuildContext context, GoRouterState state) {
            final List<List<dynamic>> csvData =
                state.extra as List<List<dynamic>>;
            return ScannerScreen(csvData: csvData);
          },
        ),
      ],
    ),
  ],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: _router,
      title: 'QR Code Scanner',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<List<dynamic>>? _csvData;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result != null) {
      final path = result.files.single.path;
      if (path != null) {
        final file = File(path);
        final input = file.openRead();
        final fields = await input
            .transform(utf8.decoder)
            .transform(const CsvToListConverter())
            .toList();
        setState(() {
          _csvData = fields;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Code Scanner'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            ElevatedButton(
              onPressed: _pickFile,
              child: const Text('Import CSV'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _csvData != null
                  ? () => context.go('/scanner', extra: _csvData)
                  : null,
              child: const Text('Scan QR Code'),
            ),
            if (_csvData != null)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('CSV data loaded: ${_csvData!.length} rows.'),
              ),
          ],
        ),
      ),
    );
  }
}

class ScannerScreen extends StatefulWidget {
  final List<List<dynamic>> csvData;

  const ScannerScreen({super.key, required this.csvData});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  MobileScannerController cameraController = MobileScannerController();
  bool _scanned = false;
  bool _isTorchOn = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        actions: [
          IconButton(
            color: _isTorchOn ? Colors.yellow : Colors.grey,
            icon: Icon(_isTorchOn ? Icons.flash_on : Icons.flash_off),
            iconSize: 32.0,
            onPressed: () {
              cameraController.toggleTorch();
              setState(() {
                _isTorchOn = !_isTorchOn;
              });
            },
          ),
          IconButton(
            color: Colors.white,
            icon: const Icon(Icons.camera_rear),
            iconSize: 32.0,
            onPressed: () => cameraController.switchCamera(),
          ),
        ],
      ),
      body: MobileScanner(
        controller: cameraController,
        onDetect: (capture) {
          if (!_scanned) {
            _scanned = true;
            final String? code = capture.barcodes.first.rawValue;
            if (code != null) {
              _verifyCode(code);
            }
          }
        },
      ),
    );
  }

  void _verifyCode(String code) {
    bool found = false;
    for (final row in widget.csvData) {
      if (row.contains(code)) {
        found = true;
        break;
      }
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(found ? 'OK' : 'Not Found'),
          content: Text(
              'The QR code value "$code" was ${found ? '' : 'not '}found in the CSV data.'),
          actions: <Widget>[
            TextButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  _scanned = false; // Allow scanning again
                });
              },
            ),
          ],
        );
      },
    );
  }
}
