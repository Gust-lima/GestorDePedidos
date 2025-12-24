import 'package:flutter/material.dart';
import 'package:frontend/api_service.dart';
import 'package:frontend/models/product.dart';
import 'package:frontend/models/client.dart';
import 'package:frontend/models/order.dart';
import 'package:frontend/services/bluetooth_printer_service.dart';
import 'package:frontend/theme/app_theme.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class CreateOrderScreen extends StatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  late Future<List<Product>> _productsFuture;
  late Future<List<Client>> _clientsFuture;

  final Map<Product, int> _selectedProductsWithQuantity = {};
  Client? _selectedClient;
  String? _orderType;
  String? _paymentMethod;
  double _totalPrice = 0.0;

  final TextEditingController _clientNameController = TextEditingController();
  final TextEditingController _clientPhoneController = TextEditingController();
  final TextEditingController _clientAddressController = TextEditingController();

  List<BluetoothInfo> _devices = [];
  BluetoothInfo? _selectedPrinter;
  final BluetoothPrinterService _printerService = BluetoothPrinterService();
  bool _isCreatingOrder = false;

  @override
  void initState() {
    super.initState();
    _productsFuture = ApiService().getProducts();
    _clientsFuture = ApiService().getClients();
    _getBluetoothInfos();
  }

  @override
  void dispose() {
    _clientNameController.dispose();
    _clientPhoneController.dispose();
    _clientAddressController.dispose();
    super.dispose();
  }

  void _getBluetoothInfos() async {
    try {
      final pairedDevices = await _printerService.getPairedDevices();
      setState(() {
        _devices = pairedDevices;
        if (_devices.isNotEmpty) {
          _selectedPrinter = _devices.first;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao carregar dispositivos Bluetooth: $e'),
          ),
        );
      }
    }
  }

  void _updateTotalPrice() {
    double total = 0.0;
    _selectedProductsWithQuantity.forEach((product, quantity) {
      total += product.price * quantity;
    });
    setState(() {
      _totalPrice = total;
    });
  }

  Future<void> _createOrder() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedProductsWithQuantity.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecione pelo menos um produto.'),
        ),
      );
      return;
    }

    if (_orderType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecione o tipo de pedido.')),
      );
      return;
    }

    if (_paymentMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecione o método de pagamento.'),
        ),
      );
      return;
    }

    setState(() => _isCreatingOrder = true);

    Client? clientToUse = _selectedClient;
    if (_selectedClient == null) {
      if (_clientNameController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Por favor, insira o nome do cliente ou selecione um existente.',
            ),
          ),
        );
        setState(() => _isCreatingOrder = false);
        return;
      }
      try {
        clientToUse = await ApiService().addClient(
          _clientNameController.text,
          phone: _clientPhoneController.text.isNotEmpty
              ? _clientPhoneController.text
              : null,
          address: _clientAddressController.text.isNotEmpty
              ? _clientAddressController.text
              : null,
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Falha ao cadastrar novo cliente: $e')),
        );
        setState(() => _isCreatingOrder = false);
        return;
      }
    }

    if (clientToUse == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Falha ao identificar o cliente.')),
      );
      setState(() => _isCreatingOrder = false);
      return;
    }

    List<Map<String, dynamic>> items = _selectedProductsWithQuantity.entries
        .map((entry) => {'product_id': entry.key.id, 'quantity': entry.value})
        .toList();

    try {
      final order = await ApiService().createOrder(
        clientToUse.id,
        _orderType!,
        _paymentMethod!,
        items,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pedido criado com sucesso!'),
            backgroundColor: AppTheme.successColor,
          ),
        );

        if (_selectedPrinter != null) {
          _printOrderReceipt(order, clientToUse);
        }

        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Falha ao criar pedido: $e')));
        setState(() => _isCreatingOrder = false);
      }
    }
  }

  Future<void> _printOrderReceipt(Order order, Client client) async {
    if (_selectedPrinter == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhuma impressora selecionada.')),
      );
      return;
    }
    try {
      final buffer = StringBuffer();
      buffer.writeln('========================');
      buffer.writeln('        BILL BURGER 🍔');
      buffer.writeln('========================');
      buffer.writeln('Pedido Nº: ${order.id.toString().padLeft(4, '0')}');
      buffer.writeln('Data: ${DateTime.now().toLocal().toString().split(' ')[0]}');
      buffer.writeln('Hora: ${TimeOfDay.now().format(context)}');
      buffer.writeln('--------------------------------');
      buffer.writeln('Cliente: ${client.name}');
      buffer.writeln('Telefone: ${client.phone ?? "N/A"}');
      buffer.writeln('--------------------------------');
      buffer.writeln('Tipo: ${_orderType?.toUpperCase()}');
      buffer.writeln('Pagamento: ${_paymentMethod?.toUpperCase()}');
      buffer.writeln('--------------------------------');
      buffer.writeln('\nITENS\n--------------------------------');
      for (var entry in _selectedProductsWithQuantity.entries) {
        buffer.writeln('${entry.value}x ${entry.key.name.padRight(20)} R\$ ${(entry.key.price * entry.value).toStringAsFixed(2).padLeft(6)}');
      }
      buffer.writeln('--------------------------------');
      buffer.writeln('Subtotal:               R\$ ${_totalPrice.toStringAsFixed(2).padLeft(6)}');
      buffer.writeln('Taxa de Entrega:        R\$  5.00');
      buffer.writeln('--------------------------------');
      buffer.writeln('TOTAL:                  R\$ ${(5 + _totalPrice).toStringAsFixed(2).padLeft(6)}');
      buffer.writeln('--------------------------------');
      buffer.writeln('\nOBSERVAÇÕES:\n- Sem cebola\n- Bacon extra');
      buffer.writeln('\n--------------------------------');
      buffer.writeln('Obrigado pela preferência! ❤️');
      buffer.writeln('Pedido feito com carinho 🍔🔥');
      buffer.writeln('========================');

      await _printerService.printReceipt(_selectedPrinter!, buffer.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recibo impresso com sucesso!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Falha ao imprimir recibo: $e')));
      }
    }
  }

  Future<void> _sendToPrinter() async {
    if (_selectedPrinter == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhuma impressora selecionada.')),
      );
      return;
    }

    if (_selectedProductsWithQuantity.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecione pelo menos um produto.'),
        ),
      );
      return;
    }

    try {
      final buffer = StringBuffer();
      buffer.writeln('BILL BURGER ');
      buffer.writeln('================');
      buffer.writeln('PRODUTOS SELECIONADOS');
      buffer.writeln('================');
      for (var entry in _selectedProductsWithQuantity.entries) {
        buffer.writeln('${entry.key.name} x${entry.value}');
        buffer.writeln(
          '  R\$ ${(entry.key.price * entry.value).toStringAsFixed(2)}',
        );
      }
      buffer.writeln('================');
      buffer.writeln('Total: R\$ ${_totalPrice.toStringAsFixed(2)}');
      buffer.writeln('================');

      await _printerService.printReceipt(_selectedPrinter!, buffer.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enviado para impressora!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao enviar para impressora: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novo Pedido'), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Seção de Produtos
              _buildSectionHeader('Produtos', Icons.fastfood),
              const SizedBox(height: 12),
              FutureBuilder<List<Product>>(
                future: _productsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Erro ao carregar produtos',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    );
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Text(
                        'Nenhum produto disponível',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    );
                  } else {
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        Product product = snapshot.data![index];
                        int quantity =
                            _selectedProductsWithQuantity[product] ?? 0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppTheme.accentColor.withOpacity(
                                        0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(
                                      Icons.fastfood,
                                      color: AppTheme.accentColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        Text(
                                          'R\$ ${product.price.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            color: AppTheme.accentColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        _buildQuantityButton(Icons.remove, () {
                                          if (quantity > 0) {
                                            setState(() {
                                              _selectedProductsWithQuantity[product] =
                                                  quantity - 1;
                                              _updateTotalPrice();
                                            });
                                          }
                                        }),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: Text(
                                            quantity.toString(),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        _buildQuantityButton(Icons.add, () {
                                          setState(() {
                                            _selectedProductsWithQuantity[product] =
                                                quantity + 1;
                                            _updateTotalPrice();
                                          });
                                        }),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  }
                },
              ),
              const SizedBox(height: 20),
              Card(
                color: AppTheme.accentColor.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total:',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        'R\$ ${_totalPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Seção de Cliente
              _buildSectionHeader('Cliente', Icons.person),
              const SizedBox(height: 12),
              FutureBuilder<List<Client>>(
                future: _clientsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Erro ao carregar clientes',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    );
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Text(
                      'Nenhum cliente cadastrado. Cadastre um novo abaixo.',
                      style: Theme.of(context).textTheme.bodySmall,
                    );
                  } else {
                    return DropdownButtonFormField<Client>(
                      decoration: const InputDecoration(
                        labelText: 'Cliente Existente',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      value: _selectedClient,
                      onChanged: (Client? newValue) {
                        setState(() {
                          _selectedClient = newValue;
                          if (newValue != null) {
                            _clientNameController.text = newValue.name;
                            _clientPhoneController.text = newValue.phone ?? '';
                            _clientAddressController.text =
                                newValue.address ?? '';
                          } else {
                            _clientNameController.clear();
                            _clientPhoneController.clear();
                            _clientAddressController.clear();
                          }
                        });
                      },
                      items: snapshot.data!.map<DropdownMenuItem<Client>>((
                        Client client,
                      ) {
                        return DropdownMenuItem<Client>(
                          value: client,
                          child: Text(client.name),
                        );
                      }).toList(),
                    );
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _clientNameController,
                decoration: const InputDecoration(
                  labelText: 'Nome do Cliente',
                  prefixIcon: Icon(Icons.person),
                  hintText: 'Novo cliente ou selecione acima',
                ),
                validator: (value) {
                  if (_selectedClient == null &&
                      (value == null || value.isEmpty)) {
                    return 'Por favor, insira o nome do cliente ou selecione um existente';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _clientPhoneController,
                decoration: const InputDecoration(
                  labelText: 'Telefone (opcional)',
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _clientAddressController,
                decoration: const InputDecoration(
                  labelText: 'Endereço (opcional)',
                  prefixIcon: Icon(Icons.location_on),
                ),
              ),
              const SizedBox(height: 20),
              // Seção de Pedido
              _buildSectionHeader('Informações do Pedido', Icons.receipt),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Tipo de Pedido',
                  prefixIcon: Icon(Icons.local_shipping),
                ),
                value: _orderType,
                onChanged: (String? newValue) {
                  setState(() {
                    _orderType = newValue;
                  });
                },
                items: <String>['retirada', 'entrega']
                    .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(_capitalize(value)),
                      );
                    })
                    .toList(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, selecione o tipo de pedido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Método de Pagamento',
                  prefixIcon: Icon(Icons.payment),
                ),
                value: _paymentMethod,
                onChanged: (String? newValue) {
                  setState(() {
                    _paymentMethod = newValue;
                  });
                },
                items: <String>['dinheiro', 'cartao', 'pix']
                    .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(_capitalize(value)),
                      );
                    })
                    .toList(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, selecione o método de pagamento';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              // Seção de Impressora
              _buildSectionHeader('Impressora Bluetooth', Icons.print),
              const SizedBox(height: 12),
              DropdownButtonFormField<BluetoothInfo>(
                decoration: const InputDecoration(
                  labelText: 'Selecionar Impressora',
                  prefixIcon: Icon(Icons.devices),
                ),
                value: _selectedPrinter,
                onChanged: (BluetoothInfo? newValue) {
                  setState(() {
                    _selectedPrinter = newValue;
                  });
                },
                items: _devices.map<DropdownMenuItem<BluetoothInfo>>((
                  BluetoothInfo device,
                ) {
                  return DropdownMenuItem<BluetoothInfo>(
                    value: device,
                    child: Text(device.name),
                  );
                }).toList(),
              ),
              if (_devices.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Nenhuma impressora encontrada',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 24),
              // Botões de Ação
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isCreatingOrder ? null : _sendToPrinter,
                      icon: const Icon(Icons.print),
                      label: const Text('Enviar Pedido'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isCreatingOrder ? null : _createOrder,
                      icon: _isCreatingOrder
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.check_circle),
                      label: const Text('Criar Pedido'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.accentColor, size: 24),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
      ],
    );
  }

  Widget _buildQuantityButton(IconData icon, VoidCallback onPressed) {
    return SizedBox(
      width: 36,
      height: 36,
      child: Material(
        color: AppTheme.accentColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(6),
          child: Icon(icon, color: AppTheme.accentColor, size: 18),
        ),
      ),
    );
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}
