import 'dart:convert';
import 'dart:typed_data';

import 'package:bluetooth_print_plus/bluetooth_print_plus.dart';
import 'package:flutter/services.dart';

class BluetoothPrinterService {
  List<BluetoothDevice> _pairedDevices = [];

  /// Scans for Bluetooth devices and returns the first set of results.
  /// Uses `bluetooth_print_plus` package scanResults stream.
  Future<List<BluetoothDevice>> getPairedDevices({Duration timeout = const Duration(seconds: 5)}) async {
    try {
      // Start scan
      await BluetoothPrintPlus.startScan(timeout: timeout);

      // Wait for first scan result emission
      final results = await BluetoothPrintPlus.scanResults.first.timeout(timeout, onTimeout: () => <BluetoothDevice>[]);

      // Stop scan
      await BluetoothPrintPlus.stopScan();

      _pairedDevices = results;
      return _pairedDevices;
    } catch (e) {
      print('Erro ao obter impressoras: $e');
      try {
        await BluetoothPrintPlus.stopScan();
      } catch (_) {}
      return [];
    }
  }

  Future<bool> connect(BluetoothDevice device) async {
    try {
      await BluetoothPrintPlus.connect(device);
      return true;
    } catch (e) {
      print('Erro ao conectar à impressora: $e');
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await BluetoothPrintPlus.disconnect();
    } catch (e) {
      print('Erro ao desconectar: $e');
    }
  }

  Future<void> printReceipt(BluetoothDevice device, String receiptContent) async {
    try {
      final connected = await connect(device);
      if (!connected) throw Exception('Não foi possível conectar à impressora.');

      // Prepare bytes (plain UTF-8 text). For ESC/POS commands you should
      // generate appropriate bytes (e.g., using esc_pos_utils) and send them.
      final content = (receiptContent.trim().isNotEmpty)
          ? receiptContent
          : '--- Recibo ---\nImpressora: ${device.name} (${device.address})\n\n';

      final bytes = Uint8List.fromList(utf8.encode(content));

      // Send raw bytes to connected device
      await BluetoothPrintPlus.write(bytes);
      print('Impressora conectada: ${device.name} (${device.address}) - bytes enviados: ${bytes.length}');

    } on PlatformException catch (e) {
      print('Erro de plataforma ao imprimir: $e');
      throw Exception('Erro de plataforma: ${e.message}');
    } catch (e) {
      print('Erro ao imprimir: $e');
      throw Exception('Falha na impressão do recibo: $e');
    } finally {
      await disconnect();
    }
  }
}
