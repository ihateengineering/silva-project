import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import '../screens/alerts_screen.dart';

class BellButton extends StatelessWidget {
  const BellButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.notifications_none),
        tooltip: 'Оповещения',
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const AlertsScreen())),
      );
}

class Panel extends StatelessWidget {
  final Widget child;
  final Color? color;
  const Panel({super.key, required this.child, this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color ?? Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      );
}

class Loader extends StatelessWidget {
  const Loader({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class ErrorBox extends StatelessWidget {
  final Object error;
  const ErrorBox(this.error, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Не удалось загрузить данные:\n$error', textAlign: TextAlign.center),
        ),
      );
}

class EmptyBox extends StatelessWidget {
  final String text;
  const EmptyBox(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center),
        ),
      );
}

String two(int n) => n.toString().padLeft(2, '0');

String updatedText(dynamic ts) {
  if (ts is! Timestamp) return 'нет данных об обновлении';
  final d = ts.toDate();
  final diff = DateTime.now().difference(d);
  final ago = diff.inMinutes < 1
      ? 'только что'
      : diff.inMinutes < 60
          ? '${diff.inMinutes} мин назад'
          : diff.inHours < 24
              ? '${diff.inHours} ч назад'
              : '${diff.inDays} дн назад';
  return 'Обновлено в ${two(d.hour)}:${two(d.minute)} · $ago';
}
