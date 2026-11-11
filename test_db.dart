import 'package:pennyytrackai/data/dao.dart';
import 'package:sqflite/sqflite.dart';

void main() async {
  // ignore: avoid_print
  print('Testing Database Initialization...');
  
  try {
    final path = await getDatabasesPath();
    // ignore: avoid_print
    print('Databases path: $path');
    
    await MyDatabase.init();
    // ignore: avoid_print
    print('Database initialized successfully!');
  } catch (e) {
    // ignore: avoid_print
    print('Error: $e');
  }
}
