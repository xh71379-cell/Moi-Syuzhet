import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MyStoryApp());

class StoryBook {
  StoryBook({required this.title, this.description = ''});
  String title;
  String description;
  Map<String, dynamic> toJson() => {'title': title, 'description': description};
  factory StoryBook.fromJson(Map<String, dynamic> j) =>
      StoryBook(title: j['title'] ?? 'Без названия', description: j['description'] ?? '');
}

class MyStoryApp extends StatelessWidget {
  const MyStoryApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Мой Сюжет',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B79)),
      scaffoldBackgroundColor: const Color(0xFFF5F7F8),
      fontFamily: 'Roboto',
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  List<StoryBook> books = [];
  bool loaded = false;

  final sections = const [
    ('Книги', Icons.menu_book_rounded),
    ('Персонажи', Icons.people_alt_rounded),
    ('Локации', Icons.place_rounded),
    ('Хронология', Icons.event_note_rounded),
    ('Архив', Icons.inventory_2_rounded),
  ];

  @override
  void initState() { super.initState(); loadBooks(); }

  Future<void> loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('books') ?? '[]';
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    if (!mounted) return;
    setState(() { books = list.map(StoryBook.fromJson).toList(); loaded = true; });
  }

  Future<void> saveBooks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('books', jsonEncode(books.map((b) => b.toJson()).toList()));
  }

  Future<void> addBook() async {
    final title = TextEditingController();
    final description = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Новая книга'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, autofocus: true, decoration: const InputDecoration(labelText: 'Название')),
        TextField(controller: description, decoration: const InputDecoration(labelText: 'Краткое описание')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Создать')),
      ],
    ));
    if (ok == true && title.text.trim().isNotEmpty) {
      setState(() => books.add(StoryBook(title: title.text.trim(), description: description.text.trim())));
      await saveBooks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = sections[tab];
    return Scaffold(
      appBar: AppBar(
        title: Text(current.$1, style: const TextStyle(fontWeight: FontWeight.w800)),
        leading: Padding(
          padding: const EdgeInsets.all(9),
          child: ClipRRect(borderRadius: BorderRadius.circular(12),
            child: Image.asset('assets/app_icon_concept.png', fit: BoxFit.cover)),
        ),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.search_rounded)),
          IconButton(onPressed: () => setState(() => tab = 4), icon: const Icon(Icons.folder_rounded)),
          IconButton(onPressed: () => showAboutDialog(context: context, applicationName: 'Мой Сюжет',
            applicationVersion: '0.1.0', children: const [Text('Личная мастерская для создания историй.')]),
            icon: const Icon(Icons.menu_rounded)),
        ],
      ),
      body: !loaded ? const Center(child: CircularProgressIndicator()) : _body(),
      floatingActionButton: tab == 0 ? FloatingActionButton.extended(
        onPressed: addBook, icon: const Icon(Icons.add), label: const Text('Новая книга')) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: sections.map((s) => NavigationDestination(
          icon: Icon(s.$2), label: s.$1)).toList(),
      ),
    );
  }

  Widget _body() {
    if (tab == 0) {
      if (books.isEmpty) return Center(child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.auto_stories_rounded, size: 68, color: Color(0xFF176B79)),
          const SizedBox(height: 14),
          const Text('Твоя первая история начинается здесь',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Создай книгу, чтобы собрать в одном месте персонажей, события и миры.',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 18),
          FilledButton.icon(onPressed: addBook, icon: const Icon(Icons.add), label: const Text('Создать книгу')),
        ]),
      ));
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: books.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => Card(
          elevation: 0, color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            leading: CircleAvatar(backgroundColor: const Color(0xFFD8EFF0),
              child: const Icon(Icons.menu_book_rounded, color: Color(0xFF176B79))),
            title: Text(books[i].title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(books[i].description.isEmpty ? 'Персонажи: 0  •  События: 0  •  Места: 0' : books[i].description),
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'delete') {
                  setState(() => books.removeAt(i));
                  await saveBooks();
                }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Удалить'))],
            ),
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => BookPage(book: books[i]))),
          ),
        ),
      );
    }
    final descriptions = [
      '', 'Здесь будут собраны персонажи твоих книг.',
      'Создавай города, страны, комнаты и другие места.',
      'Выстраивай события истории в правильном порядке.',
      'Архив сохранённых и завершённых проектов.',
    ];
    return Center(child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(sections[tab].$2, size: 58, color: const Color(0xFF176B79)),
        const SizedBox(height: 14),
        Text(sections[tab].$1, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(descriptions[tab], textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54, fontSize: 15)),
        const SizedBox(height: 14),
        const Text('Раздел подготовлен для следующего этапа разработки.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black45)),
      ]),
    ));
  }
}

class BookPage extends StatelessWidget {
  const BookPage({super.key, required this.book});
  final StoryBook book;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(book.title)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(book.description.isEmpty ? 'Описание пока не добавлено.' : book.description,
          style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 20),
        _tile(context, 'Персонажи', Icons.people_alt_rounded, 'Добавление персонажей — следующий этап.'),
        _tile(context, 'Локации', Icons.place_rounded, 'Создание мест — следующий этап.'),
        _tile(context, 'Хронология', Icons.event_note_rounded, 'Список событий — следующий этап.'),
        _tile(context, 'Заметки', Icons.notes_rounded, 'Редактор заметок — следующий этап.'),
      ],
    ),
  );
  Widget _tile(BuildContext context, String title, IconData icon, String message) =>
    Card(elevation: 0, child: ListTile(
      leading: Icon(icon, color: const Color(0xFF176B79)), title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message))),
    ));
}
