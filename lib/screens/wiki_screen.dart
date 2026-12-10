import 'package:material_ui/material_ui.dart';
import '../data/wiki_repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'crop_screen.dart';

class WikiScreen extends StatefulWidget {
  const WikiScreen({super.key});

  @override
  State<WikiScreen> createState() => _WikiScreenState();
}

class _WikiScreenState extends State<WikiScreen> {
  final _repo = WikiRepo();
  late final Stream<List<Map<String, dynamic>>> _cropsStream;

  @override
  void initState() {
    super.initState();
    _cropsStream = _repo.watchCrops();
  }

  static const _categories = [
    ('plants', 'Растения', 'Сорта и условия выращивания'),
    ('soil', 'Почва и компост', 'Улучшение почвы, ферментация'),
    ('pests', 'Вредители и грызуны', 'Как узнать и что делать'),
    ('weeds', 'Сорняки', 'Как узнать и убрать'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plant Wiki'), actions: const [BellButton()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Категории',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.forest, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final c in _categories)
            Card(
              color: Colors.white,
              elevation: 0,
              child: ListTile(
                title: Text(c.$2),
                subtitle: Text(c.$3),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ArticlesScreen(category: c.$1, title: c.$2))),
              ),
            ),
          const SizedBox(height: 12),
          Text('Популярные культуры',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.forest, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _cropsStream,
            builder: (context, snap) {
              if (snap.hasError) return ErrorBox(snap.error!);
              if (!snap.hasData) return const Padding(padding: EdgeInsets.all(16), child: Loader());
              final crops = snap.data!;
              if (crops.isEmpty) return const EmptyBox('Культур пока нет.');
              return Column(
                children: [
                  for (final c in crops)
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      child: ListTile(
                        leading: const Icon(Icons.eco, color: AppColors.forest),
                        title: Text('${c['name']}'),
                        subtitle: Text('${c['description'] ?? ''}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => CropScreen(cropId: c['id'] as String))),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class ArticlesScreen extends StatelessWidget {
  final String category;
  final String title;
  const ArticlesScreen({super.key, required this.category, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: WikiRepo().watchArticles(category),
        builder: (context, snap) {
          if (snap.hasError) return ErrorBox(snap.error!);
          if (!snap.hasData) return const Loader();
          final items = snap.data!;
          if (items.isEmpty) return const EmptyBox('Статей в этой категории пока нет.');
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final a in items)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${a['title']}',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      const Text('Как понять', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('${a['howToRecognize']}'),
                      const SizedBox(height: 8),
                      const Text('Что делать', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('${a['whatToDo']}'),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
