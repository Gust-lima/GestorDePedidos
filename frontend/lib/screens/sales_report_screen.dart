import 'package:flutter/material.dart';
import 'package:frontend/api_service.dart';
import 'package:frontend/models/order.dart';
import 'package:frontend/theme/app_theme.dart';

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key});

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  late Future<List<Order>> _ordersFuture;
  String _selectedPeriod = 'all';

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  void _loadOrders() {
    try {
      _ordersFuture = ApiService().getOrders();
    } catch (e) {
      print('Error loading orders: $e');
      _ordersFuture = Future.error(e); // Propagate the error to the FutureBuilder
    }
  }

  // 🔧 CORRIGIDO: Filtra pedidos por período
  List<Order> _filterOrdersByPeriod(List<Order> orders) {
    if (_selectedPeriod == 'all') return orders;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return orders.where((order) {
      final orderDate = order.createdAt; // Assumindo que existe no model
      
      switch (_selectedPeriod) {
        case 'today':
          return orderDate.isAfter(today);
        case 'week':
          final weekAgo = today.subtract(const Duration(days: 7));
          return orderDate.isAfter(weekAgo);
        case 'month':
          final monthAgo = DateTime(now.year, now.month - 1, now.day);
          return orderDate.isAfter(monthAgo);
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatório de Vendas'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPeriodSelector(),
            const SizedBox(height: 20),
            FutureBuilder<List<Order>>(
              future: _ordersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      children: [
                        const Icon(Icons.error_outline, color: AppTheme.errorColor, size: 48),
                        const SizedBox(height: 16),
                        Text('Erro ao carregar relatório: ${snapshot.error}'),
                      ],
                    ),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  print('No data or empty data from API');
                  return Center(
                    child: Column(
                      children: [
                        const Icon(Icons.bar_chart_outlined, color: AppTheme.accentColor, size: 48),
                        const SizedBox(height: 16),
                        const Text('Nenhum pedido encontrado'),
                      ],
                    ),
                  );
                }
                print('Data received from API: ${snapshot.data!.length} orders');

                // 🔧 CORRIGIDO: Filtra pedidos antes de calcular
                final allOrders = snapshot.data!;
                final orders = _filterOrdersByPeriod(allOrders);
                print('Orders after filtering: ${orders.length}');

                if (orders.isEmpty) {
                  return Center(
                    child: Column(
                      children: [
                        const Icon(Icons.calendar_today_outlined, color: AppTheme.accentColor, size: 48),
                        const SizedBox(height: 16),
                        const Text('Nenhum pedido no período selecionado'),
                      ],
                    ),
                  );
                }

                final totalSales = _calculateTotalSales(orders);
                final totalOrders = orders.length;
                // 🔧 CORRIGIDO: Evita divisão por zero
                final averageOrderValue = totalOrders > 0 ? totalSales / totalOrders : 0.0;

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            title: 'Total de Vendas',
                            value: 'R\$ ${totalSales.toStringAsFixed(2)}',
                            icon: Icons.trending_up,
                            color: AppTheme.successColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            title: 'Quantidade',
                            value: totalOrders.toString(),
                            icon: Icons.shopping_cart,
                            color: AppTheme.accentColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            title: 'Ticket Médio',
                            value: 'R\$ ${averageOrderValue.toStringAsFixed(2)}',
                            icon: Icons.payments,
                            color: AppTheme.warningColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            title: 'Maior Venda',
                            value: 'R\$ ${_getHighestOrder(orders).toStringAsFixed(2)}',
                            icon: Icons.star,
                            color: const Color(0xFF9B59B6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Distribuição por Tipo',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    _buildOrderTypeDistribution(orders),
                    const SizedBox(height: 24),
                    Text(
                      'Métodos de Pagamento',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    _buildPaymentMethodDistribution(orders),
                    const SizedBox(height: 24),
                    Text(
                      'Pedidos Recentes',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    _buildOrdersList(orders),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildPeriodButton('Hoje', 'today'),
          const SizedBox(width: 8),
          _buildPeriodButton('Esta Semana', 'week'),
          const SizedBox(width: 8),
          _buildPeriodButton('Este Mês', 'month'),
          const SizedBox(width: 8),
          _buildPeriodButton('Todos', 'all'),
        ],
      ),
    );
  }

  Widget _buildPeriodButton(String label, String value) {
    final isSelected = _selectedPeriod == value;
    return OutlinedButton(
      onPressed: () {
        // 🔧 CORRIGIDO: Chama setState para reconstruir a UI
        setState(() {
          _selectedPeriod = value;
        });
      },
      style: OutlinedButton.styleFrom(
        backgroundColor: isSelected ? AppTheme.accentColor : Colors.transparent,
        foregroundColor: isSelected ? Colors.white : AppTheme.accentColor,
        side: BorderSide(
          color: AppTheme.accentColor,
          width: isSelected ? 0 : 1,
        ),
      ),
      child: Text(label),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              color.withOpacity(0.1),
              color.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderTypeDistribution(List<Order> orders) {
    final distribution = <String, int>{};
    for (var order in orders) {
      distribution[order.orderType] = (distribution[order.orderType] ?? 0) + 1;
    }

    return Column(
      children: distribution.entries.map((entry) {
        final percentage = (entry.value / orders.length * 100).toStringAsFixed(1);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _capitalize(entry.key),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    '${entry.value} pedidos ($percentage%)',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: entry.value / orders.length,
                  minHeight: 8,
                  backgroundColor: AppTheme.borderColor,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.accentColor,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPaymentMethodDistribution(List<Order> orders) {
    final distribution = <String, int>{};
    for (var order in orders) {
      distribution[order.paymentMethod] = (distribution[order.paymentMethod] ?? 0) + 1;
    }

    return Column(
      children: distribution.entries.map((entry) {
        final percentage = (entry.value / orders.length * 100).toStringAsFixed(1);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _capitalize(entry.key),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    '${entry.value} pedidos ($percentage%)',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: entry.value / orders.length,
                  minHeight: 8,
                  backgroundColor: AppTheme.borderColor,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.successColor,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOrdersList(List<Order> orders) {
    // 🔧 CORRIGIDO: Ordena por data (mais recentes primeiro)
    final sortedOrders = List<Order>.from(orders)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sortedOrders.length > 5 ? 5 : sortedOrders.length,
      itemBuilder: (context, index) {
        final order = sortedOrders[index];
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.receipt,
                    color: AppTheme.accentColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pedido #${order.id}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${_capitalize(order.orderType)} - ${_capitalize(order.paymentMethod)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                // 🔧 CORRIGIDO: Mostra preço real
                Text(
                  'R\$ ${order.totalPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.successColor,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 🔧 CORRIGIDO: Calcula total real
  double _calculateTotalSales(List<Order> orders) {
    return orders.fold(0.0, (sum, order) => sum + order.totalPrice);
  }

  // 🔧 CORRIGIDO: Encontra maior venda
  double _getHighestOrder(List<Order> orders) {
    if (orders.isEmpty) return 0.0;
    return orders.map((o) => o.totalPrice).reduce((a, b) => a > b ? a : b);
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}