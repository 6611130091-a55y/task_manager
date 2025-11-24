import 'dart:convert';
import 'dart:io';

import 'task.dart';

// Manages collection of tasks
class TaskManager {
  // Private list of tasks - only accessible within class
  final List<Task> _tasks = [];
  
  // Private map for quick task lookup by ID
  final Map<String, Task> _taskMap = {};
  
  // Set of task IDs for uniqueness checking
  final Set<String> _taskIds = {};
  
  // Getter for all tasks - returns unmodifiable list
  List<Task> get allTasks => List.unmodifiable(_tasks);
  
  // Getter for pending tasks only
  List<Task> get pendingTasks => 
      _tasks.where((task) => !task.isCompleted).toList();
  
  // Getter for completed tasks only
  List<Task> get completedTasks => 
      _tasks.where((task) => task.isCompleted).toList();
  
  // Add a new task
  bool addTask(Task task) {
    // Check if task ID already exists
    if (_taskIds.contains(task.id)) {
      return false; // Task ID must be unique
    }
    
    _tasks.add(task);
    _taskMap[task.id] = task;
    _taskIds.add(task.id);
    return true;
  }
  
  // Find task by ID - returns null if not found
  Task? findTaskById(String id) {
    return _taskMap[id];
  }
  
  // Remove task by ID
  bool removeTask(String id) {
    final task = _taskMap[id];
    if (task == null) {
      return false;
    }
    
    _tasks.remove(task);
    _taskMap.remove(id);
    _taskIds.remove(id);
    return true;
  }
  
  // Get tasks due within specified days
  List<Task> getTasksDueWithin(int days) {
    final deadline = DateTime.now().add(Duration(days: days));
    return _tasks.where((task) {
      final due = task.dueDate;
      return due != null && 
             due.isBefore(deadline) && 
             !task.isCompleted;
    }).toList();
  }
  
  // Count tasks by status
  Map<String, int> getTaskStats() {
    return {
      'total': _tasks.length,
      'pending': pendingTasks.length,
      'completed': completedTasks.length,
      'overdue': _tasks.where((t) => t.isOverdue()).length,
    };
  }
  // Count tasks by Due Date (group by local date string `YYYY-MM-DD`).
  // If `includeNoDue` is true, tasks without a due date are counted under
  // the key `'No due date'`.
  Map<String, int> countTasksByDueDate({bool includeNoDue = false}) {
    final Map<String, int> counts = {};

    for (final task in _tasks) {
      final due = task.dueDate;
      if (due == null) {
        if (includeNoDue) {
          counts['No due date'] = (counts['No due date'] ?? 0) + 1;
        }
        continue;
      }

      // Use local date portion to group (avoid time-of-day differences)
      final local = due.toLocal();
      final key = '${local.year.toString().padLeft(4, '0')}-'
          '${local.month.toString().padLeft(2, '0')}-'
          '${local.day.toString().padLeft(2, '0')}';
      counts[key] = (counts[key] ?? 0) + 1;
    }

    return counts;
  }

  // Convenience: add a task from details (generates a simple unique id)
  Task addTaskFromDetails(String title, {String description = '', DateTime? dueDate}) {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final task = Task(id: id, title: title, description: description, dueDate: dueDate);
    addTask(task);
    return task;
  }

  // Edit specific fields of an existing task (partial update)
  // Returns true if the task was found and updated
  bool editTask(String id, {String? title, String? description, DateTime? dueDate, bool? isCompleted}) {
    final task = _taskMap[id];
    if (task == null) return false;

    if (title != null) task.title = title;
    if (description != null) task.description = description;
    if (dueDate != null) task.dueDate = dueDate;
    if (isCompleted != null) task.isCompleted = isCompleted;
    return true;
  }

  // Search tasks by title (case-insensitive substring match)
  List<Task> searchByTitle(String query) {
    final q = query.toLowerCase();
    return _tasks.where((t) => t.title.toLowerCase().contains(q)).toList();
  }

  // Replace an existing task (match by id). Returns true if replaced.
  bool updateTask(Task updated) {
    final existing = _taskMap[updated.id];
    if (existing == null) return false;

    // Replace in list preserving position
    final index = _tasks.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      _tasks[index] = updated;
    }

    // Update map
    _taskMap[updated.id] = updated;
    // _taskIds already contains the id
    return true;
  }

  // Convert the manager to a JSON-serializable map
  Map<String, dynamic> toJson() {
    return {
      'tasks': _tasks.map((t) => t.toJson()).toList(),
    };
  }

  // Load tasks from a decoded JSON map (replaces existing tasks)
  void fromJson(Map<String, dynamic> json) {
    final items = json['tasks'] as List<dynamic>?;
    if (items == null) return;

    _tasks.clear();
    _taskMap.clear();
    _taskIds.clear();

    for (final item in items) {
      final map = Map<String, dynamic>.from(item as Map);
      final task = Task.fromJson(map);
      _tasks.add(task);
      _taskMap[task.id] = task;
      _taskIds.add(task.id);
    }
  }

  // Save tasks to a JSON file at [path]. Overwrites existing file.
  Future<void> saveToFile(String path) async {
    final file = File(path);
    final content = jsonEncode(toJson());
    await file.writeAsString(content);
  }

  // Load tasks from a JSON file at [path]. Replaces current tasks.
  Future<void> loadFromFile(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw FileSystemException('File not found', path);
    }

    final content = await file.readAsString();
    final decoded = jsonDecode(content) as Map<String, dynamic>;
    fromJson(decoded);
  }
 
}