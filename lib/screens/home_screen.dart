import 'package:flutter/material.dart';

import '../models/todo.dart';
import '../services/auth_service.dart';
import '../services/todo_service.dart';
import '../widgets/todo_card.dart';
import '../widgets/user_avatar.dart';
import 'add_todo_screen.dart';
import 'edit_todo_screen.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final TodoService _todoService = TodoService();
  List<Todo> _todos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTodos();
  }

  Future<void> _loadTodos() async {
    setState(() => _isLoading = true);
    final todos = await _todoService.getTodos();
    setState(() {
      _todos = todos;
      _isLoading = false;
    });
  }

  Future<void> _toggleTodoCompleted(Todo todo) async {
    final updatedTodo = todo.copyWith(isCompleted: !todo.isCompleted);
    final success = await _todoService.updateTodo(updatedTodo);
    if (success) {
      _loadTodos();
    }
  }

  Future<void> _deleteTodo(Todo todo) async {
    final success = await _todoService.deleteTodo(todo.id!);
    if (success) {
      _loadTodos();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Todo deleted')),
      );
    }
  }

  Future<void> _editTodo(Todo todo) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditTodoScreen(todo: todo),
      ),
    );
    if (result == true) {
      _loadTodos();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Todos'),
        actions: [
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                child: ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Sign Out'),
                  onTap: () {
                    Navigator.pop(context);
                    _authService.signOut();
                  },
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: UserAvatar(
                name: user?.name ?? 'User',
                avatarUrl: user?.avatarUrl,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _todos.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.task_alt, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No todos yet!',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
            Text(
              'Tap + to add your first todo',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadTodos,
        child: ListView.builder(
          itemCount: _todos.length,
          itemBuilder: (context, index) {
            final todo = _todos[index];
            return TodoCard(
              todo: todo,
              onToggleCompleted: () => _toggleTodoCompleted(todo),
              onDelete: () => _deleteTodo(todo),
              onEdit: () => _editTodo(todo),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddTodoScreen(),
            ),
          );
          if (result == true) {
            _loadTodos();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}