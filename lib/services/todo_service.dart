import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/todo.dart';
import 'notification_service.dart';

class TodoService {
  final _supabase = Supabase.instance.client;
  final _notificationService = NotificationService();

  Future<List<Todo>> getTodos() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Add retry logic for network issues
      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          final response = await _supabase
              .from('todos')
              .select('id, title, deadline, user_id, is_completed, created_at')
              .eq('user_id', userId)
              .order('deadline', ascending: true)
              .timeout(const Duration(seconds: 10));

          return (response as List)
              .map((todo) => Todo.fromJson(todo))
              .toList();
        } catch (e) {
          print('Get todos attempt ${attempt + 1} failed: $e');
          if (attempt == 2) rethrow; // Last attempt, rethrow the error
          await Future.delayed(Duration(seconds: attempt + 1)); // Wait before retry
        }
      }
      return [];
    } catch (e) {
      print('Get todos error: $e');
      return [];
    }
  }

  Future<Todo?> addTodo(String title, DateTime deadline) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final todoData = {
        'title': title,
        'deadline': deadline.toIso8601String(),
        'user_id': userId,
        'is_completed': false,
      };

      final response = await _supabase
          .from('todos')
          .insert(todoData)
          .select('id, title, deadline, user_id, is_completed, created_at')
          .single()
          .timeout(const Duration(seconds: 10));

      final newTodo = Todo.fromJson(response);

      // Schedule notification
      try {
        await _notificationService.scheduleNotification(newTodo);
      } catch (e) {
        print('Notification scheduling failed: $e');
        // Don't fail the todo creation if notification fails
      }

      return newTodo;
    } catch (e) {
      print('Add todo error: $e');
      return null;
    }
  }

  Future<bool> updateTodo(Todo todo) async {
    try {
      final updateData = {
        'title': todo.title,
        'deadline': todo.deadline.toIso8601String(),
        'is_completed': todo.isCompleted,
      };

      await _supabase
          .from('todos')
          .update(updateData)
          .eq('id', todo.id!)
          .timeout(const Duration(seconds: 10));

      // Update notification
      try {
        if (todo.isCompleted) {
          await _notificationService.cancelNotification(todo.id!);
        } else {
          await _notificationService.scheduleNotification(todo);
        }
      } catch (e) {
        print('Notification update failed: $e');
        // Don't fail the todo update if notification fails
      }

      return true;
    } catch (e) {
      print('Update todo error: $e');
      return false;
    }
  }

  Future<bool> deleteTodo(int todoId) async {
    try {
      await _supabase
          .from('todos')
          .delete()
          .eq('id', todoId)
          .timeout(const Duration(seconds: 10));

      // Cancel notification
      try {
        await _notificationService.cancelNotification(todoId);
      } catch (e) {
        print('Notification cancellation failed: $e');
        // Don't fail the todo deletion if notification fails
      }

      return true;
    } catch (e) {
      print('Delete todo error: $e');
      return false;
    }
  }

  // Additional helper methods for better CRUD operations
  Future<Todo?> getTodoById(int todoId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('todos')
          .select('id, title, deadline, user_id, is_completed, created_at')
          .eq('id', todoId)
          .eq('user_id', userId)
          .single()
          .timeout(const Duration(seconds: 10));

      return Todo.fromJson(response);
    } catch (e) {
      print('Get todo by ID error: $e');
      return null;
    }
  }

  Future<bool> toggleTodoCompletion(int todoId) async {
    try {
      final todo = await getTodoById(todoId);
      if (todo == null) return false;

      final updatedTodo = todo.copyWith(isCompleted: !todo.isCompleted);
      return await updateTodo(updatedTodo);
    } catch (e) {
      print('Toggle todo completion error: $e');
      return false;
    }
  }

  Future<List<Todo>> getCompletedTodos() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('todos')
          .select('id, title, deadline, user_id, is_completed, created_at')
          .eq('user_id', userId)
          .eq('is_completed', true)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 10));

      return (response as List)
          .map((todo) => Todo.fromJson(todo))
          .toList();
    } catch (e) {
      print('Get completed todos error: $e');
      return [];
    }
  }

  Future<List<Todo>> getPendingTodos() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('todos')
          .select('id, title, deadline, user_id, is_completed, created_at')
          .eq('user_id', userId)
          .eq('is_completed', false)
          .order('deadline', ascending: true)
          .timeout(const Duration(seconds: 10));

      return (response as List)
          .map((todo) => Todo.fromJson(todo))
          .toList();
    } catch (e) {
      print('Get pending todos error: $e');
      return [];
    }
  }
}