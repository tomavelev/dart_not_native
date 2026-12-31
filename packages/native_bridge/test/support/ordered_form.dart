/// Shared traversal fixture for the Flutter, browser and native hosts.
/// Run from the repository root with flutter run -t
/// packages/native_bridge/test/support/ordered_form.dart
library;

import 'package:dart_not_native/widgets.dart';

void main() => runApp(const OrderedForm());

class OrderedForm extends StatefulWidget {
  const OrderedForm({super.key, this.onSubmit});

  final ValueChanged<String>? onSubmit;

  @override
  State<OrderedForm> createState() => _OrderedFormState();
}

class _OrderedFormState extends State<OrderedForm> {
  final skipped = FocusNode(skipTraversal: true);
  bool changed = false;
  String focused = 'none';
  int submitted = 0;

  @override
  void dispose() {
    skipped.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget field(
      String name,
      double rank, {
      bool enabled = true,
      FocusNode? node,
    }) => FocusTraversalOrder(
      order: NumericFocusOrder(rank),
      child: TextField(
        key: ValueKey(name),
        focusNode: node,
        enabled: enabled,
        decoration: InputDecoration(hintText: name),
        textInputAction: name == 'Last'
            ? TextInputAction.previous
            : TextInputAction.next,
        onFocus: () => setState(() => focused = name),
        onSubmitted: (_) {
          widget.onSubmit?.call(name);
          setState(() => submitted++);
        },
      ),
    );

    return Scaffold(
      body: FocusTraversalGroup(
        policy: const OrderedTraversalPolicy(),
        child: Column(
          children: [
            Text('Focused: $focused, submitted: $submitted'),
            field('Last', changed ? 3 : 4),
            field('First', 1),
            field('Disabled', 2, enabled: false),
            field('Skipped', 2, node: skipped),
            field('Middle', 3),
            TextButton(
              onPressed: () => setState(() => changed = !changed),
              child: const Text('Change order'),
            ),
            TextButton(
              onPressed: () => FocusScope.of(context).nextFocus(),
              child: const Text('Advance'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showOrderedDialog(BuildContext page) async {
  await showDialog<void>(
    context: page,
    builder: (_) => Column(
      children: [
        const FocusTraversalOrder(
          order: NumericFocusOrder(2),
          child: TextField(key: ValueKey('last')),
        ),
        const FocusTraversalOrder(
          order: NumericFocusOrder(1),
          child: TextField(
            key: ValueKey('first'),
            textInputAction: TextInputAction.next,
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(page),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
