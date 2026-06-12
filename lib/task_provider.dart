import 'package:flutter/material.dart';

class TaskProvider with ChangeNotifier {
  // State: Daftar tugas
  final List<String> _tasks = [];

  // Getter untuk membaca data tugas
  List<String> get tasks => _tasks;

  // Fungsi menambah tugas baru
  void addTask(String task) {
    _tasks.add(task);
    notifyListeners(); // Memperbarui UI yang mendengarkan provider ini
  }

  // Fungsi menghapus semua tugas
  void clearTasks() {
    _tasks.clear();
    notifyListeners();
  }
}