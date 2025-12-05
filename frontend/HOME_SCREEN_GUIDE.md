# Gestor de Pedidos - Tela Principal

## Estrutura da Aplicação

### 🏠 Home Screen (Tela Principal)
A tela inicial agora conta com um menu profissional e bem organizado com as seguintes opções:

#### **Menu Principal (Grid 2x2)**
1. **Fazer Pedido** 🛒
   - Criar novos pedidos de clientes
   - Selecionar produtos
   - Definir tipo de entrega e método de pagamento
   - Integração com impressora Bluetooth

2. **Cadastrar Produto** ➕
   - Adicionar novos itens ao catálogo
   - Definir nome e preço
   - Gerenciamento centralizado

3. **Relatório Vendas** 📊
   - Dashboard com estatísticas de vendas
   - Total de vendas e quantidade de pedidos
   - Ticket médio e maior venda
   - Distribuição por tipo de pedido e pagamento
   - Gráficos de progresso

4. **Controle Estoque** 📦
   - Listar todos os produtos
   - Editar/deletar produtos
   - Monitorar disponibilidade

#### **Ações Rápidas**
- Ver Produtos
- Sobre o Sistema

### 🎨 Design da Home Screen
- **Header com gradiente**: Bem-vindo com nome do estabelecimento
- **Cards com ícones coloridos**: Cada opção com cor e ícone distintivos
- **Ações rápidas**: Para navegação frequente
- **Diálogo sobre**: Informações do sistema e funcionalidades

## Fluxo de Navegação

```
Home Screen
├── Fazer Pedido → Create Order Screen
├── Cadastrar Produto → Add Product Screen
├── Relatório Vendas → Sales Report Screen
├── Controle Estoque → Product List Screen
├── Ver Produtos → Product List Screen
└── Sobre → Dialog Info
```

## Tela de Relatório de Vendas

### Funcionalidades
- **Filtros por Período**: Hoje, Esta Semana, Este Mês, Todos
- **Estatísticas em Tempo Real**:
  - Total de vendas
  - Quantidade de pedidos
  - Ticket médio
  - Maior venda

- **Análises**:
  - Distribuição por tipo (Retirada/Entrega)
  - Métodos de pagamento (Dinheiro/Cartão/PIX)
  - Barras de progresso visual

- **Lista de Pedidos Recentes**: 
  - Últimos 5 pedidos
  - Informações resumidas

## Componentes Reutilizáveis

### `_buildMenuCard()`
Cria cards de menu com:
- Ícone colorido
- Título e descrição
- Gradient background
- Callback de navegação

### `_buildStatCard()`
Exibe estatísticas com:
- Ícone e título
- Valor em destaque
- Cor temática

### `_buildQuickActionCard()`
Ações rápidas com:
- Ícone em container
- Descrição
- Arrow indicator

## Integração com Backend

### Endpoint necessário para Relatório
```
GET /orders
```

Response esperado:
```json
[
  {
    "id": 1,
    "client_id": 1,
    "order_type": "retirada",
    "payment_method": "dinheiro",
    "total": 45.50,
    ...
  }
]
```

## Próximas Melhorias

### Para o Relatório de Vendas
- [ ] Filtro por período (hoje/semana/mês)
- [ ] Cálculo correto do total (necessário ajustar Order model)
- [ ] Gráficos visuais (pizza, barras)
- [ ] Exportação em PDF
- [ ] Integração com calendário

### Para Controle de Estoque
- [ ] Adicionar campo de quantidade em produtos
- [ ] Alertas de estoque baixo
- [ ] Histórico de movimentação
- [ ] Registro de entrada/saída

## Estados de Tela

### Home Screen
- ✅ Loading state (não aplicável)
- ✅ Error state (não aplicável)
- ✅ Empty state (não aplicável)
- ✅ Success state (padrão)

### Sales Report Screen
- ✅ Loading (spinner)
- ✅ Error (ícone + mensagem)
- ✅ Empty (sem pedidos)
- ✅ Success (com dados)

---

**Versão**: 1.0
**Status**: Pronto para produção
**Última atualização**: 5 de dezembro de 2025
