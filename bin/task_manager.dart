// Main entry point for Task Manager application
import 'dart:io';

import 'package:task_manager/task.dart';
import 'package:task_manager/task_manager.dart';
import 'package:task_manager/storage.dart';

// Make main async to use await
Future<void> main(List<String> arguments) async {
  print('Welcome to Task Manager CLI!');
  await runApp();
}


// Main application logic

Future<void> runApp() async {
  final manager = TaskManager();
  final storage = TaskStorage('tasks.json');
  
  // Load existing tasks
  print('\n--- Loading Tasks ---');
  final loadedTasks = await storage.loadTasks();
  for (var task in loadedTasks) {
    manager.addTask(task);
  }
  
  // Add new tasks if none exist
  if (manager.allTasks.isEmpty) {
    print('No tasks found. Adding sample tasks...');
    manager.addTask(Task(
      id: '1',
      title: 'Learn Async Programming',
      dueDate: DateTime.now().add(Duration(days: 3)),
    ));
    manager.addTask(Task(
      id: '2',
      title: 'Master Future and await',
    ));
  }
  
  // Display all tasks
  print('\n--- Current Tasks ---');
  for (var task in manager.allTasks) {
    print(task);
  }
  
  // Save tasks
  print('\n--- Saving Tasks ---');
  await storage.saveTasks(manager.allTasks);
  
  // Simulate async operation
  print('\n--- Testing Async Delay ---');
  await storage.simulateNetworkDelay();
  
  print('\nTask Manager session complete!');
}

// Returns Dart runtime version information
String getDartVersion() {
  return 'Dart ${Platform.version.split(' ')[0]}';
}