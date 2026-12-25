import 'package:material_ui/material_ui.dart';

import 'spike/spike_screen.dart';

void main() {
  runApp(const AiReplyApp());
}

class AiReplyApp extends StatelessWidget {
  const AiReplyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Reply Assistant',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      // Task 2: the spike screen. Task 13 replaces it with the real app.
      home: const SpikeScreen(),
    );
  }
}
