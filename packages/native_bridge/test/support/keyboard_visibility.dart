/// Native keyboard avoidance in a short form and a scrolling bottom sheet.
library;

import 'package:dart_not_native/widgets.dart';

void main() => runApp(
  const Scaffold(
    appBar: AppBar(title: Text('Keyboard visibility')),
    body: SingleChildScrollView(child: _Form()),
  ),
);

class _Form extends StatefulWidget {
  const _Form({this.sheet = false});

  final bool sheet;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final focus = FocusNode();
  final controller = TextEditingController();

  @override
  void dispose() {
    focus.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.sheet ? 'Sheet' : 'Form';
    final value = controller.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('$name start'),
        const SizedBox(height: 720),
        if (!widget.sheet)
          TextButton(
            onPressed: () => showModalBottomSheet(
              context: context,
              builder: (_) => const _Form(sheet: true),
            ),
            child: const Text('Open sheet'),
          ),
        TextButton(
          onPressed: focus.hasFocus ? focus.unfocus : focus.requestFocus,
          child: Text('${focus.hasFocus ? 'Dismiss' : 'Focus'} $name'),
        ),
        TextField(
          key: ValueKey(name),
          controller: controller,
          focusNode: focus,
          autocorrect: false,
          onFocus: () => setState(() {}),
          onBlur: () => setState(() {}),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: '$name message',
            floatingLabelBehavior: widget.sheet
                ? FloatingLabelBehavior.never
                : FloatingLabelBehavior.auto,
            helperText: '$name characters ${value.length}',
            errorText: value.isNotEmpty && value != 'abc'
                ? '$name needs three letters.\nKeep typing in this field.\nEnter abc to continue.'
                : null,
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}
