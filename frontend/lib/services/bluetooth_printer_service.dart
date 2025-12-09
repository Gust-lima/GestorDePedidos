import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class BluetoothPrinterService {
  List<BluetoothInfo> _pairedDevices = [];
  String? _connectedDeviceAddress;

  /// Obtém a lista de dispositivos Bluetooth pareados
  Future<List<BluetoothInfo>> getPairedDevices({Duration timeout = const Duration(seconds: 5)}) async {
    try {
      // Verifica se o Bluetooth está habilitado
      final bool isEnabled = await PrintBluetoothThermal.bluetoothEnabled;
      
      if (!isEnabled) {
        print('Bluetooth não está habilitado');
        return [];
      }

      // Obtém dispositivos pareados
      _pairedDevices = await PrintBluetoothThermal.pairedBluetooths;
      return _pairedDevices;
    } catch (e) {
      print('Erro ao obter impressoras: $e');
      return [];
    }
  }

  /// Conecta a um dispositivo Bluetooth
  Future<bool> connect(BluetoothInfo device) async {
    try {
      final bool result = await PrintBluetoothThermal.connect(
        macPrinterAddress: device.macAdress,
      );
      
      if (result) {
        _connectedDeviceAddress = device.macAdress;
        print('Conectado à impressora: ${device.name} (${device.macAdress})');
      }
      
      return result;
    } catch (e) {
      print('Erro ao conectar à impressora: $e');
      return false;
    }
  }

  /// Desconecta da impressora
  Future<void> disconnect() async {
    try {
      await PrintBluetoothThermal.disconnect;
      _connectedDeviceAddress = null;
      print('Desconectado da impressora');
    } catch (e) {
      print('Erro ao desconectar: $e');
    }
  }

  /// Verifica se está conectado a uma impressora
  Future<bool> isConnected() async {
    try {
      return await PrintBluetoothThermal.connectionStatus;
    } catch (e) {
      return false;
    }
  }

  /// Imprime um recibo em texto simples
  Future<void> printReceipt(
    BluetoothInfo device, 
    String receiptContent,
    {int fontSize = 2, // Tamanho padrão: médio (1=normal, 2=médio, 3=grande, 4=muito grande)
     int endSpacing = 3} // Número de linhas em branco no final (padrão: 3)
  ) async {
    try {
      // Verifica se já está conectado
      final bool alreadyConnected = await isConnected();
      
      // Se não estiver conectado, tenta conectar
      if (!alreadyConnected) {
        final connected = await connect(device);
        if (!connected) {
          throw Exception('Não foi possível conectar à impressora.');
        }
      }

      // Prepara o conteúdo
      final content = (receiptContent.trim().isNotEmpty)
          ? receiptContent
          : '--- Recibo ---\nImpressora: ${device.name} (${device.macAdress})\n\n';

      // Adiciona linhas em branco no final
      final contentWithSpacing = content + ('\n' * endSpacing);

      // Imprime usando writeString com PrintTextSize
      await PrintBluetoothThermal.writeString(
        printText: PrintTextSize(
          size: fontSize,
          text: contentWithSpacing,
        ),
      );

      print('Impressora conectada: ${device.name} (${device.macAdress}) - conteúdo enviado');
    } catch (e) {
      print('Erro ao imprimir: $e');
      throw Exception('Falha na impressão do recibo: $e');
    } finally {
      // Opcional: desconectar após impressão
      // await disconnect();
    }
  }

  /// Imprime um recibo formatado (com tamanhos de fonte diferentes)
  Future<void> printFormattedReceipt(
    BluetoothInfo device, {
    String? header,
    String? body,
    String? footer,
  }) async {
    try {
      final bool alreadyConnected = await isConnected();
      
      if (!alreadyConnected) {
        final connected = await connect(device);
        if (!connected) {
          throw Exception('Não foi possível conectar à impressora.');
        }
      }

      // Cabeçalho (tamanho grande)
      if (header != null && header.isNotEmpty) {
        await PrintBluetoothThermal.writeString(
          printText: PrintTextSize(
            size: 3,
            text: '$header\n',
          ),
        );
      }

      // Separador
      await PrintBluetoothThermal.writeString(
        printText: PrintTextSize(
          size: 1,
          text: '-------------------------------------------\n',
        ),
      );

      // Corpo (tamanho normal)
      if (body != null && body.isNotEmpty) {
        await PrintBluetoothThermal.writeString(
          printText: PrintTextSize(
            size: 1,
            text: '$body\n',
          ),
        );
      }

      // Separador
      await PrintBluetoothThermal.writeString(
        printText: PrintTextSize(
          size: 1,
          text: '-------------------------------------------\n',
        ),
      );

      // Rodapé (tamanho médio)
      if (footer != null && footer.isNotEmpty) {
        await PrintBluetoothThermal.writeString(
          printText: PrintTextSize(
            size: 2,
            text: '$footer\n\n\n',
          ),
        );
      }

      print('Recibo formatado impresso com sucesso');
    } catch (e) {
      print('Erro ao imprimir recibo formatado: $e');
      throw Exception('Falha na impressão: $e');
    }
  }

  /// Imprime bytes raw (para comandos ESC/POS customizados)
  Future<void> printRawBytes(BluetoothInfo device, List<int> bytes) async {
    try {
      final bool alreadyConnected = await isConnected();
      
      if (!alreadyConnected) {
        final connected = await connect(device);
        if (!connected) {
          throw Exception('Não foi possível conectar à impressora.');
        }
      }

      await PrintBluetoothThermal.writeBytes(bytes);
      print('Bytes raw enviados: ${bytes.length}');
    } catch (e) {
      print('Erro ao imprimir bytes: $e');
      throw Exception('Falha ao enviar bytes: $e');
    }
  }

  /// Retorna o endereço MAC do dispositivo conectado
  String? get connectedDeviceAddress => _connectedDeviceAddress;

  /// Retorna a lista de dispositivos pareados em cache
  List<BluetoothInfo> get pairedDevices => _pairedDevices;
}