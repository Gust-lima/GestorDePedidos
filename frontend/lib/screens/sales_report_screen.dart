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
  String _selectedPeriod = 'today';

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  void _loadOrders() {
    // Por enquanto, carregamos todos os pedidos
    // Em uma versão futura, filtrar por período
    _ordersFuture = ApiService().getOrders();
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
            // Filtro por período
            _buildPeriodSelector(),
            const SizedBox(height: 20),
            // Estatísticas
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
                        Text('Erro ao carregar relatório'),
                      ],
                    ),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      children: [
                        const Icon(Icons.bar_chart_outlined, color: AppTheme.accentColor, size: 48),
                        const SizedBox(height: 16),
                        Text('Nenhum pedido encontrado'),
                      ],
                    ),
                  );
                }

                final orders = snapshot.data!;
                final totalSales = _calculateTotalSales(orders);
                final totalOrders = orders.length;
                final averageOrderValue = totalSales / totalOrders;

                return Column(
                  children: [
                    // Cards de Estatísticas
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
                    // Seção de Tipos de Pedido
                    Text(
                      'Distribuição por Tipo',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    _buildOrderTypeDistribution(orders),
                    const SizedBox(height: 24),
                    // Seção de Métodos de Pagamento
                    Text(
                      'Métodos de Pagamento',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    _buildPaymentMethodDistribution(orders),
                    const SizedBox(height: 24),
                    // Lista de Pedidos Recentes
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
        setState(() => _selectedPeriod = value);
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
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: orders.length > 5 ? 5 : orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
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
                Text(
                  'R\$ 0,00',
                  style: TextStyle(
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


  double _calculateTotalSales(List<Order> orders) {
    double total = 0;
    // Nota: Como o Order model não armazena o total,
    // isso será um placeholder. Necessário ajustar o modelo.
    total = orders.length * 0; // Será atualizado quando o modelo for completo
    return total;
  }

  double _getHighestOrder(List<Order> orders) {
    double highest = 0;
    // Placeholder - será atualizado
    highest = orders.isNotEmpty ? highest : 0;
    return highest;
  }
  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}
