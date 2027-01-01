/// Compact native fixture for maestro/native/flows/keyboard_actions.yaml.
/// Keep the observations above the keyboard even on a short screen.
library;

import 'package:dart_not_native/widgets.dart';

void main() => runApp(const KeyboardActions());

class KeyboardActions extends StatefulWidget {
  const KeyboardActions({super.key});

  @override
  State<KeyboardActions> createState() => _KeyboardActionsState();
}

class _KeyboardActionsState extends State<KeyboardActions> {
  static const actions = [
    TextInputAction.search,
    TextInputAction.go,
    TextInputAction.send,
    TextInputAction.continueAction,
    TextInputAction.join,
    TextInputAction.route,
    TextInputAction.emergencyCall,
    TextInputAction.newline,
  ];

  int page = 0;
  int submissions = 0;
  String last = 'none';
  String focused = 'none';
  int lines = 1;
  bool locked = false;
  final message = TextEditingController();

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Widget field(TextInputAction action) {
    final name = action.name;
    final multiline = action == TextInputAction.newline;
    return TextField(
      key: ValueKey(name),
      controller: multiline ? message : null,
      enabled: !multiline || !locked,
      decoration: InputDecoration(
        hintText: 'Field $name',
        prefixIcon: multiline ? const Icon(Icons.edit) : null,
        suffixIcon: multiline
            ? IconButton(
                tooltip: 'Lock message',
                icon: const Icon(Icons.lock),
                onPressed: () => setState(() => locked = true),
              )
            : null,
      ),
      textInputAction: action,
      maxLines: multiline ? 3 : 1,
      autocorrect: false,
      onFocus: () => setState(() => focused = name),
      onBlur: () {
        if (focused == name) setState(() => focused = 'none');
      },
      onSubmitted: (value) => setState(() {
        submissions++;
        last = '$name $value';
      }),
      onChanged: multiline
          ? (value) => setState(() => lines = value.split('\n').length)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AppBar(title: Text('Keyboard actions')),
    body: SingleChildScrollView(
      child: Column(
        children: [
          Text('Focus $focused'),
          Text('Submits $submissions from $last'),
          Text(locked ? 'Message locked' : 'Lines $lines'),
          if (page == 0) ...[
            field(TextInputAction.next),
            const TextField(
              key: ValueKey('disabled'),
              enabled: false,
              decoration: InputDecoration(hintText: 'Disabled'),
            ),
            field(TextInputAction.previous),
          ] else
            field(actions[page - 1]),
          TextButton(
            key: const ValueKey('cycle'),
            onPressed: () => setState(() {
              page = (page + 1) % (actions.length + 1);
              focused = 'none';
              lines = 1;
              locked = false;
              message.clear();
            }),
            child: const Text('Change action'),
          ),
        ],
      ),
    ),
  );
}
