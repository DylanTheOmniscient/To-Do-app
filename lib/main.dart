import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'database_helper.dart';

void main() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit(); //загрузка нативной библиотеки
    databaseFactory = databaseFactoryFfi; //замена стд фабрики на FFI
  }
  
  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget { //статический
  const TodoApp({super.key});

  @override //аннотация для ловки ошибок
  Widget build(BuildContext context) {
    return MaterialApp( //оболочка
      debugShowCheckedModeBanner: false,  //дебаг лента
      title: 'To-Do',
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget { //постоянно обновляется
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState(); //хранит все данные (_tasks) и управление экраном
}

class _HomeScreenState extends State<HomeScreen> {
  List<Task> _tasks = [];
  final DatabaseHelper _dbHelper = DatabaseHelper.instance; //Все методы _HomeScreenState используют этот же _dbHelper для работы с базой

  @override
  void initState() {
    super.initState();
    _loadTasks(); //загрузка задач из бд
  }

  Future<void> _loadTasks() async {
    final tasks = await _dbHelper.getTasks();
    setState(() {
      _tasks = tasks; //обновление списка задач
    });
  }

  void _showAddDialog() {
    final titleController = TextEditingController(); //поле ввода
    final descController = TextEditingController();

    showDialog(
      context: context, //ередаёт информацию о том, где сейчас находится программа, чтобы окно всплыло в правильном месте.
      builder: (context) {
        return AlertDialog( //готовый виджет
          title: const Text('Новая задача'),
          content: Column(
            mainAxisSize: MainAxisSize.min,  
            children: [
              TextField(  //первое поле
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Название',
                  hintText: 'Например: Купить молоко',
                  border: OutlineInputBorder(), //рамка вокруг поля
                ),
                autofocus: true,  //курсор
              ),
              const SizedBox(height: 12),
              TextField(  //второе поле
                controller: descController,
                decoration: const InputDecoration(
                  labelText: 'Описание',
                  hintText: 'Детали задачи',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),  //закрывает текущее окно и возвращает на предыдущий экран
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () async {
                if (titleController.text.trim().isNotEmpty) { //если строка пустая, то не закроется
                  final task = Task(
                    title: titleController.text.trim(),
                    description: descController.text.trim(),
                  );
                  await _dbHelper.insert(task); //запись в бд
                  await _loadTasks();             //обнолвение списка на экране
                  Navigator.pop(context); //закрыть окно
                }
              },
              child: const Text('Добавить'),
            ),
          ],
        );
      },
    );
  }

  void _showEditDialog(Task task) {
    final titleController = TextEditingController(text: task.title);
    final descController = TextEditingController(text: task.description);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Редактировать задачу'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Название',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(
                  labelText: 'Описание',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () async {
                if (titleController.text.trim().isNotEmpty) {
                  final updatedTask = task.copy(
                    title: titleController.text.trim(),
                    description: descController.text.trim(),
                  );
                  await _dbHelper.update(updatedTask); // ← в базу
                  await _loadTasks();
                  Navigator.pop(context);
                }
              },
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteTask(int id) async {
    await _dbHelper.delete(id); 
    await _loadTasks(); //перезагрузка списка
  }

  Future<void> _toggleTask(Task task) async {
    task.isDone = !task.isDone;
    await _dbHelper.update(task); // сохраняем статус
    await _loadTasks(); 
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar( //шапка
        title: const Text('Мои задачи'),
        backgroundColor: const Color.fromARGB(255, 255, 219, 244),
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: NetworkImage(
              'https://i.pinimg.com/originals/ab/a7/99/aba7996525a545184a43766390fa06b3.jpg?nii=t',
            ),
            fit: BoxFit.cover,
            opacity: 0.25,
          ),
        ),
        child: _tasks.isEmpty
            ? const Center(
                child: Text(
                  'Нет задач. Нажмите +',
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              )
            : ListView.builder( //просмотр списка по мере необходимости
                itemCount: _tasks.length,
                itemBuilder: (context, index) {
                  final task = _tasks[index];
                  return ListTile(
                    onTap: () => _showEditDialog(task),
                    leading: Checkbox(
                      value: task.isDone,
                      onChanged: (_) => _toggleTask(task),
                    ),
                    title: Text(
                      task.title,
                      style: TextStyle(
                        color: task.isDone ? Colors.grey : Colors.black87,
                        decoration: task.isDone
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: task.description.isNotEmpty
                        ? Text(
                            task.description,
                            style: TextStyle(
                              color: task.isDone ? Colors.grey : Colors.black54,
                              decoration: task.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          )
                        : null,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteTask(task.id!),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}