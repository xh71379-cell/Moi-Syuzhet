import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyStoryApp());
}

class MyStoryApp extends StatelessWidget {
  const MyStoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Мой Сюжет',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7956A8)),
      ),
      home: const HomePage(),
    );
  }
}

class StoryBook {
  StoryBook({required this.title, required this.description});
  final String title;
  final String description;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;
  bool loading = true;
  List<StoryBook> books = [];
  static const storageKey = 'my_story_books';

  @override
  void initState() {
    super.initState();
    loadBooks();
  }

  Future<void> loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(storageKey) ?? [];
    final loaded = saved.map((item) {
      final split = item.split('\n');
      return StoryBook(
        title: split.isNotEmpty ? split.first : '',
        description: split.length > 1 ? split.sublist(1).join('\n') : '',
      );
    }).toList();
    if (!mounted) return;
    setState(() {
      books = loaded;
      loading = false;
    });
  }

  Future<void> saveBooks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      storageKey,
      books.map((b) => '${b.title}\n${b.description}').toList(),
    );
  }

  Future<void> addBook() async {
    final title = TextEditingController();
    final description = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Новая книга'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Название',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Краткое описание',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Создать'),
          ),
        ],
      ),
    );

    if (ok == true && title.text.trim().isNotEmpty) {
      setState(() {
        books.add(StoryBook(
          title: title.text.trim(),
          description: description.text.trim(),
        ));
      });
      await saveBooks();
    }
    title.dispose();
    description.dispose();
  }

  Future<void> deleteBook(int index) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить книгу?'),
        content: Text('«${books[index].title}» будет удалена.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() => books.removeAt(index));
      await saveBooks();
    }
  }

  Widget booksPage() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (books.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book_rounded, size: 72),
              const SizedBox(height: 16),
              const Text(
                'Твоя первая история начинается здесь',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: addBook,
                icon: const Icon(Icons.add),
                label: const Text('Создать книгу'),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: books.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) => Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.menu_book)),
          title: Text(books[index].title),
          subtitle: Text(
            books[index].description.isEmpty
                ? 'Пока без описания'
                : books[index].description,
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => deleteBook(index),
          ),
        ),
      ),
    );
  }

  Widget placeholder(String title, IconData icon) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 28),
              child: Text(
                'Этот раздел появится в следующих обновлениях.',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pages = [
      booksPage(),
      placeholder('Персонажи', Icons.people_outline),
      placeholder('Локации', Icons.place_outlined),
      placeholder('Хронология', Icons.timeline),
      placeholder('Архив', Icons.archive_outlined),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мой Сюжет'),
        centerTitle: true,
      ),
      body: IndexedStack(index: selectedIndex, children: pages),
      floatingActionButton: selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: addBook,
              icon: const Icon(Icons.add),
              label: const Text('Создать книгу'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Книги',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Персонажи',
          ),
          NavigationDestination(
            icon: Icon(Icons.place_outlined),
            selectedIcon: Icon(Icons.place),
            label: 'Локации',
          ),
          NavigationDestination(icon: Icon(Icons.timeline), label: 'Хронология'),
          NavigationDestination(
            icon: Icon(Icons.archive_outlined),
            selectedIcon: Icon(Icons.archive),
            label: 'Архив',
          ),
        ],
      ),
    );
  }
  class StoryItem {
  StoryItem({
    required this.title,
    required this.description,
    this.iconCode = 0,
  });
  String title;
  String description;
  int iconCode; // индекс иконки для персонажа/локации и т.п.
  }
  List<StoryItem> characters = [];
static const charactersKey = 'my_characters';

Future<void> loadCharacters() async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getStringList(charactersKey) ?? [];
  characters = saved.map((s) {
    final parts = s.split('\\n');
    return StoryItem(
      title: parts.isNotEmpty ? parts[0] : '',
      description: parts.length > 1 ? parts.sublist(1).join('\\n') : '',
    );
  }).toList();
  if (mounted) setState(() {});
}

Future<void> saveCharacters() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(
    charactersKey,
    characters.map((c) => '${c.title}\\n${c.description}').toList(),
  );
}

Future<void> addCharacter() async {
  final title = TextEditingController();
  final description = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Новый персонаж'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: title,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Имя',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: description,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Описание (характер, роль, внешность...)',
              border: OutlineInputBorder(),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Добавить')),
      ],
    ),
  );
  if (ok == true && title.text.trim().isNotEmpty) {
    setState(() {
      characters.add(StoryItem(
        title: title.text.trim(),
        description: description.text.trim(),
      ));
    });
    await saveCharacters();
  }
  title.dispose();
  description.dispose();
}

Widget charactersPage() {
  if (characters.isEmpty) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.people_outline, size: 72),
          const SizedBox(height: 16),
          const Text('Пока нет персонажей'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: addCharacter,
            icon: const Icon(Icons.add),
            label: const Text('Добавить персонажа'),
          ),
        ],
      ),
    );
  }
  return ListView.separated(
    padding: const EdgeInsets.all(16),
    itemCount: characters.length,
    separatorBuilder: (_, __) => const SizedBox(height: 8),
    itemBuilder: (ctx, i) => Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(characters[i].title),
        subtitle: Text(characters[i].description.isEmpty ? 'Без описания' : characters[i].description),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            setState(() => characters.removeAt(i));
            await saveCharacters();
          },
        ),
      ),
    ),
  );
}
}
