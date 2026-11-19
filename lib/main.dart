import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MasmorraVivaApp());
}

class MasmorraVivaApp extends StatelessWidget {
  const MasmorraVivaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Masmorra Viva',
      home: Scaffold(body: Center(child: Text('Masmorra Viva'))),
    );
  }
}
