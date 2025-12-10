import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// --------------------- MODEL TODO ---------------------
class Todo {
  String id;
  String title;
  bool isCompleted;
  DateTime createdAt;

  Todo({
    required this.id,
    required this.title,
    this.isCompleted = false,
    required this.createdAt,
  });

  factory Todo.fromJson(Map<String, dynamic> json) {
    return Todo(
      id: json['id'],
      title: json['title'],
      isCompleted: json['isCompleted'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

// --------------------- MODEL SHOPPING ---------------------
class ShoppingItem {
  String id;
  String name;
  int quantity;
  bool bought;

  ShoppingItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.bought = false,
  });

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'],
      name: json['name'],
      quantity: json['quantity'],
      bought: json['bought'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'bought': bought,
    };
  }
}

void main() {
  runApp(MyApp());
}

// ---------------- APP WITH NAVIGATION -------------------
class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  int _index = 0;

  final screens = [
    TodoListScreen(),
    ShoppingListScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: screens[_index],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _index,
          onTap: (i) => setState(() => _index = i),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.checklist),
              label: "Todo",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart),
              label: "Shopping",
            ),
          ],
        ),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

// --------------------- TODO LIST SCREEN ---------------------
class TodoListScreen extends StatefulWidget {
  @override
  _TodoListScreenState createState() => _TodoListScreenState();
}

class _TodoListScreenState extends State<TodoListScreen> {
  List<Todo> todos = [];
  String currentFilter = 'Semua';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTodos();
  }

  Future<void> _loadTodos() async {
    final prefs = await SharedPreferences.getInstance();
    String? todosString = prefs.getString('todos');

    if (todosString != null) {
      List list = jsonDecode(todosString);
      setState(() {
        todos = list.map((e) => Todo.fromJson(e)).toList();
      });
    }
    setState(() => isLoading = false);
  }

  Future<void> _saveTodos() async {
    final prefs = await SharedPreferences.getInstance();
    String encoded = jsonEncode(todos.map((e) => e.toJson()).toList());
    prefs.setString('todos', encoded);
  }

  void _addTodo(String title) {
    setState(() {
      todos.add(Todo(
        id: DateTime.now().toString(),
        title: title,
        createdAt: DateTime.now(),
      ));
    });
    _saveTodos();
  }

  void _updateTodo(int index, String title) {
    setState(() {
      todos[index].title = title;
    });
    _saveTodos();
  }

  void _toggleTodoStatus(int index) {
    setState(() {
      todos[index].isCompleted = !todos[index].isCompleted;
    });
    _saveTodos();
  }

  void _deleteTodo(int index) {
    final removed = todos[index];
    setState(() {
      todos.removeAt(index);
    });
    _saveTodos();

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Todo dihapus'),
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () {
          setState(() {
            todos.insert(index, removed);
          });
          _saveTodos();
        },
      ),
    ));
  }

  List<Todo> _getFilteredTodos() {
    if (currentFilter == 'Selesai') {
      return todos.where((e) => e.isCompleted).toList();
    } else if (currentFilter == 'Belum Selesai') {
      return todos.where((e) => !e.isCompleted).toList();
    }
    return todos;
  }

  void _showTodoDialog({int? index}) {
    bool edit = index != null;
    TextEditingController ctrl =
    TextEditingController(text: edit ? todos[index!].title : "");

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(edit ? "Edit Todo" : "Tambah Todo"),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(labelText: "Judul"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text("Batal")),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.isNotEmpty) {
                edit
                    ? _updateTodo(index!, ctrl.text)
                    : _addTodo(ctrl.text);
                Navigator.pop(c);
              }
            },
            child: Text(edit ? "Update" : "Tambah"),
          )
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    return "${d.day}/${d.month}/${d.year}  ${d.hour}:${d.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredTodos();

    return Scaffold(
      appBar: AppBar(
        title: Text("Todo List"),
        actions: [
          PopupMenuButton(
            onSelected: (v) => setState(() => currentFilter = v),
            itemBuilder: (c) => const [
              PopupMenuItem(value: "Semua", child: Text("Semua")),
              PopupMenuItem(value: "Selesai", child: Text("Selesai")),
              PopupMenuItem(value: "Belum Selesai", child: Text("Belum Selesai")),
            ],
          )
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : filtered.isEmpty
          ? Center(child: Text("Tidak ada todo"))
          : ListView.builder(
        itemCount: filtered.length,
        itemBuilder: (c, i) {
          final todo = filtered[i];
          final realIndex = todos.indexOf(todo);

          return Card(
            child: ListTile(
              leading: Checkbox(
                value: todo.isCompleted,
                onChanged: (_) => _toggleTodoStatus(realIndex),
              ),
              title: Text(
                todo.title,
                style: TextStyle(
                  decoration: todo.isCompleted
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              subtitle: Text(_formatDate(todo.createdAt)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.edit, color: Colors.blue),
                    onPressed: () =>
                        _showTodoDialog(index: realIndex),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteTodo(realIndex),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTodoDialog(),
        child: Icon(Icons.add),
      ),
    );
  }
}

// --------------------- SHOPPING LIST SCREEN ---------------------
class ShoppingListScreen extends StatefulWidget {
  @override
  _ShoppingListScreenState createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  List<ShoppingItem> items = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    String? data = prefs.getString('shopping_list');

    if (data != null) {
      List list = jsonDecode(data);
      setState(() {
        items = list.map((e) => ShoppingItem.fromJson(e)).toList();
      });
    }
    setState(() => isLoading = false);
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    String encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    prefs.setString('shopping_list', encoded);
  }

  void _addItem(String name, int qty) {
    setState(() {
      items.add(ShoppingItem(
        id: DateTime.now().toString(),
        name: name,
        quantity: qty,
      ));
    });
    _saveItems();
  }

  void _toggleBought(int index) {
    setState(() {
      items[index].bought = !items[index].bought;
    });
    _saveItems();
  }

  void _deleteItem(int index) {
    final removed = items[index];
    setState(() {
      items.removeAt(index);
    });
    _saveItems();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Item dihapus"),
        action: SnackBarAction(
          label: "UNDO",
          onPressed: () {
            setState(() {
              items.insert(index, removed);
            });
            _saveItems();
          },
        ),
      ),
    );
  }

  void _showAddDialog() {
    TextEditingController nameC = TextEditingController();
    TextEditingController qtyC = TextEditingController(text: "1");

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text("Tambah Barang"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameC,
              decoration: InputDecoration(labelText: "Nama barang"),
            ),
            TextField(
              controller: qtyC,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Jumlah"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text("Batal")),
          ElevatedButton(
            onPressed: () {
              if (nameC.text.isNotEmpty &&
                  int.tryParse(qtyC.text) != null) {
                _addItem(nameC.text, int.parse(qtyC.text));
                Navigator.pop(c);
              }
            },
            child: Text("Tambah"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Shopping List")),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : items.isEmpty
          ? Center(child: Text("Belum ada barang"))
          : ListView.builder(
        itemCount: items.length,
        itemBuilder: (c, i) {
          final item = items[i];
          return Card(
            child: ListTile(
              leading: Checkbox(
                value: item.bought,
                onChanged: (_) => _toggleBought(i),
              ),
              title: Text(
                item.name,
                style: TextStyle(
                  decoration:
                  item.bought ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Text("Jumlah: ${item.quantity}"),
              trailing: IconButton(
                icon: Icon(Icons.delete, color: Colors.red),
                onPressed: () => _deleteItem(i),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: Icon(Icons.add),
      ),
    );
  }
}
