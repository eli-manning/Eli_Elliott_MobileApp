import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shopping_list_app/data/categories.dart';
import 'package:shopping_list_app/models/grocery_item.dart';
import 'package:shopping_list_app/models/person.dart';
import 'package:shopping_list_app/screens/edit_item.dart';
import 'package:shopping_list_app/screens/profile_screen.dart';
import 'package:shopping_list_app/widgets/new_item.dart';

import 'package:http/http.dart' as http;

class GroceryList extends StatefulWidget {
  const GroceryList({
    super.key,
    required this.accountId,
    required this.initialName,
    required this.onLogout,
  });

  final String accountId;
  final String initialName;
  final VoidCallback onLogout;

  @override
  State<GroceryList> createState() => _GroceryListState();
}

class _GroceryListState extends State<GroceryList> {
  List<GroceryItem> _groceryItems = [];
  var _isLoading = true;
  String? _error;
  late String _displayName;

  @override
  void initState() {
    super.initState();
    _displayName =
        widget.initialName.isEmpty ? widget.accountId : widget.initialName;
    _loadItems();
  }

  void _loadItems() async {
    final url = Uri.https(
      'csc322a-fa25-man-default-rtdb.firebaseio.com',
      'users/${widget.accountId}.json',
    );

    try {
      final response = await http.get(url);
      if (!mounted) {
        return;
      }
      if (response.statusCode >= 400) {
        setState(() {
          _error = 'Failed to fetch data. Please try again later.';
          _isLoading = false;
        });
        return;
      }
      if (response.body == 'null') {
        setState(() {
          _groceryItems = [];
          _isLoading = false;
          _error = null;
        });
        return;
      }

      final decoded = json.decode(response.body);
      if (decoded is! Map<String, dynamic>) {
        setState(() {
          _error = 'Unexpected data format.';
          _isLoading = false;
        });
        return;
      }

      final nameValue = decoded['name']?.toString();
      final itemsNode = decoded['items'];

      final List<GroceryItem> loadedItems = [];
      if (itemsNode is Map<String, dynamic>) {
        for (final entry in itemsNode.entries) {
          final value = entry.value;
          if (value is! Map<String, dynamic>) {
            continue;
          }

          final itemName = value['name']?.toString();
          final categoryTitle = value['category']?.toString();
          final rawQuantity = value['quantity'];

          if (itemName == null ||
              itemName.trim().isEmpty ||
              categoryTitle == null ||
              categoryTitle.trim().isEmpty) {
            continue;
          }

          int? quantity;
          if (rawQuantity is int) {
            quantity = rawQuantity;
          } else if (rawQuantity is double) {
            quantity = rawQuantity.toInt();
          } else if (rawQuantity != null) {
            quantity = int.tryParse(rawQuantity.toString());
          }
          if (quantity == null || quantity <= 0) {
            continue;
          }

          dynamic category;
          try {
            category = categories.entries
                .firstWhere(
                  (catItem) => catItem.value.title == categoryTitle,
                )
                .value;
          } catch (_) {
            category = null;
          }
          if (category == null) {
            continue;
          }

          loadedItems.add(
            GroceryItem(
              id: entry.key,
              name: itemName,
              quantity: quantity,
              category: category,
            ),
          );
        }
      }

      setState(() {
        _groceryItems = loadedItems;
        _isLoading = false;
        _error = null;
        final trimmedName = nameValue?.trim();
        if (trimmedName != null && trimmedName.isNotEmpty) {
          _displayName = trimmedName;
        } else if (_displayName.isEmpty) {
          _displayName = widget.accountId;
        }
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Something went wrong. Try again later.';
        _isLoading = false;
      });
    }
  }

  void _editItem(GroceryItem item, int index) async {
    final updated = await Navigator.of(context).push<GroceryItem>(
      MaterialPageRoute(builder: (_) => EditItem(item: item)),
    );

    if (updated == null) return;

    setState(() {
      _groceryItems[index] = updated;
    });

    final url = Uri.https(
      'csc322a-fa25-man-default-rtdb.firebaseio.com',
      'users/${widget.accountId}/items/${item.id}.json',
    );

    await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'name': updated.name,
        'quantity': updated.quantity,
        'category': updated.category.title,
      }),
    );
  }

  void _addItem() async {
    final newItem = await Navigator.of(context).push<GroceryItem>(
      MaterialPageRoute(
        builder: (context) => NewItem(accountId: widget.accountId),
      ),
    );
    if (newItem == null) {
      return;
    }
    setState(() {
      _groceryItems.add(newItem);
    });
  }

  void _removeItem(GroceryItem item) async {
    final index = _groceryItems.indexOf(item);
    setState(() {
      _groceryItems.remove(item);
    });

    final url = Uri.https(
      'csc322a-fa25-man-default-rtdb.firebaseio.com',
      'users/${widget.accountId}/items/${item.id}.json',
    );

    final response = await http.delete(url);

    if (response.statusCode >= 400) {
      setState(() {
        _groceryItems.insert(index, item);
      });
    }
  }

  void _editProfile() async {
    final updated = await Navigator.of(context).push<Person>(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          accountId: widget.accountId,
          initialName: _displayName,
          initialPassword: '',
        ),
      ),
    );

    if (updated == null) return;

    final url = Uri.https(
      'csc322a-fa25-man-default-rtdb.firebaseio.com',
      'users/${widget.accountId}.json',
    );

    final userPayload = <String, dynamic>{
      'name': updated.name,
    };
    if (updated.password != null) {
      userPayload['password'] = updated.password;
    }

    final response = await http.patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode(userPayload),
    );

    if (!mounted) {
      return;
    }

    if (response.statusCode >= 400) {
      setState(() {
        _error = 'Could not update profile. Please try again later.';
      });
      return;
    }

    setState(() {
      _error = null;
      final trimmedName = updated.name.trim();
      _displayName = trimmedName.isEmpty ? widget.accountId : trimmedName;
    });
  }

  String _formatDisplayName() {
    final value = _displayName.trim();
    if (value.isEmpty) {
      return widget.accountId;
    }
    if (value.length == 1) {
      return value.toUpperCase();
    }
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    Widget content = Center(child: Text('No items added yet.'));

    if (_isLoading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (_groceryItems.isNotEmpty) {
      content = ListView.builder(
        itemCount: _groceryItems.length,
        itemBuilder: (context, index) => Dismissible(
          onDismissed: (direction) {
            _removeItem(_groceryItems[index]);
          },
          key: ValueKey(_groceryItems[index].id),
          child: ListTile(
            title: Text(_groceryItems[index].name),
            leading: Container(
              width: 24,
              height: 24,
              color: _groceryItems[index].category.color,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_groceryItems[index].quantity.toString()),
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () {
                    _editItem(_groceryItems[index], index);
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_error != null) {
      content = Center(child: Text(_error!));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('Welcome ${_formatDisplayName()}: Grocery List'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
          IconButton(onPressed: _addItem, icon: const Icon(Icons.add)),
        ],
      ),
      body: content,
      bottomNavigationBar: FloatingActionButton(onPressed: (){
        _editProfile();
      },
      child: Icon(Icons.person),
      ),
    );
  }
}
