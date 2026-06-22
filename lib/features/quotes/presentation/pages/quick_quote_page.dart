import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class QuickQuotePage extends StatefulWidget {
  const QuickQuotePage({super.key});

  @override
  State<QuickQuotePage> createState() => _QuickQuotePageState();
}

class _QuickQuotePageState extends State<QuickQuotePage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, _QuoteCartItem> _cart = <String, _QuoteCartItem>{};
  late final AnimationController _cartAnimationController;
  late final Animation<double> _cartScaleAnimation;

  String _query = '';

  static final List<_QuoteItem> _fallbackItems = <_QuoteItem>[
    _QuoteItem(
      id: 'buffet-criollo',
      name: 'Buffet criollo',
      category: 'Menu',
      price: 38,
    ),
    _QuoteItem(
      id: 'buffet-ejecutivo',
      name: 'Buffet ejecutivo',
      category: 'Menu',
      price: 45,
    ),
    _QuoteItem(
      id: 'bocaditos-mixtos',
      name: 'Bocaditos mixtos',
      category: 'Complemento',
      price: 18,
    ),
    _QuoteItem(
      id: 'mozo-evento',
      name: 'Mozo por evento',
      category: 'Personal',
      price: 90,
    ),
    _QuoteItem(
      id: 'menaje-basico',
      name: 'Menaje basico',
      category: 'Logistica',
      price: 12,
    ),
    _QuoteItem(
      id: 'barra-bebidas',
      name: 'Barra de bebidas',
      category: 'Bebidas',
      price: 25,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _cartAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _cartScaleAnimation = Tween<double>(begin: 1, end: 1.18).animate(
      CurvedAnimation(parent: _cartAnimationController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _cartAnimationController.dispose();
    super.dispose();
  }

  void _addToCart(_QuoteItem item) {
    setState(() {
      _cart.update(
        item.id,
        (_QuoteCartItem current) =>
            current.copyWith(quantity: current.quantity + 1),
        ifAbsent: () => _QuoteCartItem(item: item, quantity: 1),
      );
    });

    _cartAnimationController.forward().then((_) {
      if (mounted) {
        _cartAnimationController.reverse();
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('${item.name} agregado al cotizador.'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _removeFromCart(_QuoteItem item) {
    setState(() {
      final _QuoteCartItem? current = _cart[item.id];
      if (current == null) {
        return;
      }

      if (current.quantity <= 1) {
        _cart.remove(item.id);
      } else {
        _cart[item.id] = current.copyWith(quantity: current.quantity - 1);
      }
    });
  }

  void _showDetails(_QuoteItem item, List<_QuoteItem> items) {
    final List<_QuoteItem> recommendations = _recommendItems(item, items);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          minChildSize: 0.36,
          maxChildSize: 0.90,
          builder: (BuildContext context, ScrollController controller) {
            return ListView(
              controller: controller,
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                Center(
                  child: Container(
                    width: 52,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8DEE9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text('${item.category} - ${_money(item.price)}'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _addToCart(item);
                  },
                  icon: const Icon(Icons.add_shopping_cart_outlined),
                  label: const Text('Agregar al cotizador'),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Recomendados',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (recommendations.isEmpty)
                  const Text('No hay recomendaciones similares.')
                else
                  ...recommendations.map((_QuoteItem recommendation) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.recommend_outlined),
                      ),
                      title: Text(recommendation.name),
                      subtitle: Text(
                        '${recommendation.category} - ${_money(recommendation.price)}',
                      ),
                      trailing: IconButton.filledTonal(
                        tooltip: 'Agregar',
                        onPressed: () {
                          _addToCart(recommendation);
                        },
                        icon: const Icon(Icons.add),
                      ),
                    );
                  }),
              ],
            );
          },
        );
      },
    );
  }

  void _showCart() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter modalSetState) {
            final List<_QuoteCartItem> items = _cart.values.toList();

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Cotizacion rápida',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('Aun no hay items agregados.')),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (BuildContext context, int index) {
                          return const Divider();
                        },
                        itemBuilder: (BuildContext context, int index) {
                          final _QuoteCartItem cartItem = items[index];

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(cartItem.item.name),
                            subtitle: Text(
                              '${cartItem.quantity} x ${_money(cartItem.item.price)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                IconButton(
                                  tooltip: 'Quitar',
                                  onPressed: () {
                                    _removeFromCart(cartItem.item);
                                    modalSetState(() {});
                                  },
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                IconButton.filledTonal(
                                  tooltip: 'Agregar',
                                  onPressed: () {
                                    _addToCart(cartItem.item);
                                    modalSetState(() {});
                                  },
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Total estimado',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        _money(_cartTotal),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<_QuoteItem> _filterItems(List<_QuoteItem> items) {
    final String query = _query.trim().toLowerCase();

    if (query.isEmpty) {
      return items;
    }

    return items.where((_QuoteItem item) {
      return item.name.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
    }).toList();
  }

  List<_QuoteItem> _recommendItems(
    _QuoteItem reference,
    List<_QuoteItem> items,
  ) {
    final List<_QuoteItem> recommendations = items
        .where((_QuoteItem item) => item.id != reference.id)
        .toList();

    recommendations.sort((_QuoteItem first, _QuoteItem second) {
      final int firstScore = _similarityScore(first, reference);
      final int secondScore = _similarityScore(second, reference);
      return secondScore.compareTo(firstScore);
    });

    return recommendations.take(3).toList();
  }

  int _similarityScore(_QuoteItem item, _QuoteItem reference) {
    int score = 0;

    if (item.category == reference.category) {
      score += 5;
    }

    final List<String> referenceWords = reference.name.toLowerCase().split(' ');
    final String itemName = item.name.toLowerCase();

    for (final String word in referenceWords) {
      if (word.length > 2 && itemName.contains(word)) {
        score += 2;
      }
    }

    return score;
  }

  int get _cartCount {
    return _cart.values.fold<int>(0, (int total, _QuoteCartItem item) {
      return total + item.quantity;
    });
  }

  num get _cartTotal {
    return _cart.values.fold<num>(0, (num total, _QuoteCartItem item) {
      return total + (item.item.price * item.quantity);
    });
  }

  String _money(num value) {
    return NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ').format(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle('Cotizador'),
        actions: <Widget>[
          Stack(
            children: <Widget>[
              IconButton(
                tooltip: 'Ver cotizacion',
                onPressed: _showCart,
                icon: ScaleTransition(
                  scale: _cartScaleAnimation,
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
              ),
              if (_cartCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$_cartCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('productos')
              .orderBy('nombre')
              .snapshots(),
          builder: (BuildContext context, snapshot) {
            final List<_QuoteItem> items =
                snapshot.hasData && snapshot.data!.docs.isNotEmpty
                ? snapshot.data!.docs.map(_QuoteItem.fromFirestore).toList()
                : _fallbackItems;
            final List<_QuoteItem> filteredItems = _filterItems(items);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: <Widget>[
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: <Widget>[
                        BrandLogo(
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Cotizador operativo',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text('Busqueda, recomendados y total estimado'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: (String value) {
                    setState(() {
                      _query = value;
                    });
                  },
                  decoration: const InputDecoration(
                    labelText: 'Buscar producto o servicio',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator(),
                if (filteredItems.isEmpty)
                  const Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No se encontraron productos.'),
                    ),
                  )
                else
                  ...filteredItems.map((_QuoteItem item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _QuoteItemCard(
                        item: item,
                        priceText: _money(item.price),
                        onTap: () {
                          _showDetails(item, items);
                        },
                        onAdd: () {
                          _addToCart(item);
                        },
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _QuoteItemCard extends StatelessWidget {
  const _QuoteItemCard({
    required this.item,
    required this.priceText,
    required this.onTap,
    required this.onAdd,
  });

  final _QuoteItem item;
  final String priceText;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.12),
                child: Icon(
                  Icons.room_service_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${item.category} - $priceText'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Agregar',
                onPressed: onAdd,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuoteItem {
  const _QuoteItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
  });

  final String id;
  final String name;
  final String category;
  final num price;

  factory _QuoteItem.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data();

    return _QuoteItem(
      id: document.id,
      name: _readString(data, 'nombre', fallback: 'Sin nombre'),
      category: _readString(data, 'categoria', fallback: 'General'),
      price: _readNum(data, 'precio'),
    );
  }

  static String _readString(
    Map<String, dynamic> data,
    String key, {
    String fallback = '',
  }) {
    final Object? value = data[key];
    return value is String ? value : fallback;
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is num ? value : 0;
  }
}

class _QuoteCartItem {
  const _QuoteCartItem({required this.item, required this.quantity});

  final _QuoteItem item;
  final int quantity;

  _QuoteCartItem copyWith({int? quantity}) {
    return _QuoteCartItem(item: item, quantity: quantity ?? this.quantity);
  }
}
