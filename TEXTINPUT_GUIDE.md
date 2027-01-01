# Text Input & Forms Guide

Text entry in dart_not_native is a plain-Flutter `TextField`, from
`package:dart_not_native/widgets.dart`. Validated forms come two ways, and
this guide covers both:

- **Flutter's `Form`** - `GlobalKey<FormState>`, `TextFormField(validator:,
  onSaved:)`. What an existing Flutter app already has; it moves over as it
  is.
- **The framework's form model** - a `FormBuilder` that declares fields and
  validators in Dart, bound to the screen with `ModelTextFormField`. More
  than Flutter's: async validators, cross-field rules, undo.

The names changed on 2026-10-03, when the widget layer took Flutter's shape:
`Form`, `FormField` and `TextFormField` are Flutter's widgets now, and the
model that used to carry those names is `FormModel`, `FormFieldModel` and
`ModelTextFormField(field:)`.

The field itself is the platform's own editor - `UITextField` on iOS, `EditText`
on Android, `<input>`/`<textarea>` on the web, a Flutter `TextField` under the
Flutter engine - while the code stays a plain Flutter `TextField`.

## Keyboard preferences

For codes or identifiers, use `autocorrect: false` and
`enableSuggestions: false` on `TextField` or `TextFormField`. Both default
to true. These are keyboard hints. They do not prevent storage or autofill.

Flutter receives both flags directly. Android requests autocorrection for
ordinary text and disables correction along with suggestions when suggestions
are off. iOS controls correction and spell checking separately and can turn
off inline predictions on iOS 17 and later. Browsers receive `autocorrect`,
`spellcheck` and `writingsuggestions` hints. Keyboard and browser support varies.

## A single text field

```dart
final _name = TextEditingController();

TextField(
  controller: _name,
  decoration: const InputDecoration(
    labelText: 'Name',
    hintText: 'Ada Lovelace',
  ),
  onChanged: (value) => setState(() => _greeting = 'Hi, $value'),
  onSubmitted: (value) => _save(value),
)
```

`TextField` takes `controller`, `decoration` (`labelText` / `hintText` /
`helperText` / `errorText`, a `prefixIcon` and a `suffixIcon`), `obscureText`
for passwords, `keyboardType`, `textCapitalization`, `maxLength`, `readOnly`
with `onTap` (the field that opens a date picker), `enabled`, `maxLines`, and
the events `onChanged` / `onSubmitted` / `onEditingComplete`. `onFocus` and
`onBlur` are the framework's own additions.

The field is the platform's, and takes the look it is given: the colour, size
and weight of `style`, and from `InputDecoration` the fill (`filled`,
`fillColor`), the outline (`border` - none, an underline or a box, with its
colour, width and radius) and the room inside (`contentPadding`). A field
that says none of it keeps the platform's own. What does not travel is the
borders for a field's other states (`focusedBorder`, `errorBorder`), and the
styles of the label, hint and helper.

### Reading and setting the value

A `TextEditingController` is the value:

```dart
final text = _name.text;   // read
_name.text = 'Ada';        // set programmatically
_name.clear();             // clear
```

Setting `text`, assigning a new `value`, or calling `clear()` updates the
focused field. Ordinary typing updates the controller without asking the
renderer to write the same text back. An app edit or a formatter correction
increments the field's version so the renderer can distinguish the correction
from an echo of earlier typing.

### Selection and input formatters

Assign `value` to replace text and move the caret together. Offsets count
UTF-16 code units, like Dart's `String.length`.

```dart
final code = TextEditingController();
code.value = const TextEditingValue(
  text: '1234',
  selection: TextSelection(baseOffset: 1, extentOffset: 3),
);

final field = TextFormField(
  controller: code,
  inputFormatters: [
    FilteringTextInputFormatter.digitsOnly,
    TextInputFormatter.withFunction(
      (oldValue, next) => next.text.length <= 6 ? next : oldValue,
    ),
  ],
);
```

Both `TextField` and `TextFormField` apply the list in order to user edits.
Each formatter receives the same old value and the previous formatter's
result. Programmatic assignments bypass formatting. A rejected edit restores
the accepted value without repeating `onChanged`.

Selection is reported with text edits. Moving only the caret in the platform
editor may leave the controller's selection unchanged. Formatting waits for
a committed edit when a renderer reports active composition. The browser
sends the committed text at composition end.

### The keyboard's return key, and where the label sits

```dart
TextField(
  controller: _email,
  textInputAction: TextInputAction.next,   // advances to the next field
  decoration: const InputDecoration(
    labelText: 'Email',
    // The label floats into the field's outline by default, as in Flutter.
    // FloatingLabelBehavior.never draws it above the field instead - which is
    // what the native iOS renderer does either way, since UIKit has no
    // floating label.
    floatingLabelBehavior: FloatingLabelBehavior.auto,
  ),
)
```

For single-line fields, `TextInputAction.next` and `TextInputAction.previous`
submit the current value once and move to the next or previous editable
field in reading order. Both skip disabled fields. On iOS, Previous uses
the Done key and still moves backward. Android uses Done for
`continueAction`, `join`, `route` and `emergencyCall`. The keyboard may show
an icon in place of a word.

On Android and iOS, Return in a multiline field inserts a line break and
keeps the field focused. It does not call `onSubmitted`. Set `maxLines` to
a value greater than one to try it. On iOS these fields use a scrollable
`UITextView`. Secure entry stays single-line.

The [native keyboard flow](maestro/native/README.md#keyboard-actions)
shows the focused field, the submitted value and the submission count.

### Keeping a message above the keyboard

In a scrolling Android or iOS form, use `InputDecoration.helperText` for a
hint or live count and `errorText` for a validation message. The error
replaces the helper. The renderer measures the field together with its
label and message, including inside a bottom sheet. A separate `Text`
below the field is outside that measurement.

If the field already fits, the scroll position stays put. If the keyboard
leaves too little space for the whole field, the editor takes priority,
then the line with the caret. See the [short form and sheet
check](maestro/native/README.md#keyboard-visibility).

### Choosing a field order

Use `FocusTraversalGroup` and `FocusTraversalOrder` from
`package:dart_not_native/widgets.dart` when the logical sequence differs
from the layout. Here the email field is drawn second and visited first.

```dart
FocusTraversalGroup(
  policy: const OrderedTraversalPolicy(),
  child: Column(children: [
    FocusTraversalOrder(
      order: const NumericFocusOrder(2),
      child: TextFormField(
        decoration: const InputDecoration(labelText: 'Name'),
        textInputAction: TextInputAction.previous,
      ),
    ),
    FocusTraversalOrder(
      order: const NumericFocusOrder(1),
      child: TextFormField(
        decoration: const InputDecoration(labelText: 'Email'),
        textInputAction: TextInputAction.next,
      ),
    ),
  ]),
)
```

Lower ranks come first. Equal ranks keep their widget order, followed by
unranked fields in widget order. A nested group occupies one position in
its parent. Wrap the group in `FocusTraversalOrder` to rank it as a unit.
Use `WidgetOrderTraversalPolicy` to ignore the ranks inside a group.
The order is recalculated on rebuild.

Tab and Shift+Tab move between fields without submitting. Next and
Previous submit once and move to the adjacent editable field.
`FocusScope.of(context).nextFocus()` and `previousFocus()` use the same
field order and wrap at either end. A dialog or sheet has its own field
order. While it is open, traversal stays in the topmost modal.

Disabled and read-only fields, fields with `FocusNode(skipTraversal: true)`
or `canRequestFocus: false`, and groups with
`descendantsAreTraversable: false` are skipped. A skipped field can still
receive an explicit focus request. Ordering applies to mounted text fields,
including `TextFormField`. Other controls such as buttons keep their host's
keyboard behavior.

To try the shared test form, run the following from the repository root
on Android or iOS.

```sh
flutter run -t packages/native_bridge/test/support/ordered_form.dart
```

Start in First. Tab should visit Middle and then Last. Shift+Tab returns to
Middle. Next from First and Previous from Last should each submit once
and focus Middle. Choose **Change order** and start from First again.
Last now ties with Middle and wins by widget order, so the sequence is
First, Last, Middle.

### Asking for the keyboard from the app

A screen whose whole point is one field takes the keyboard as it opens:

```dart
TextField(autofocus: true, decoration: const InputDecoration(hintText: 'Search'))
```

Anything later goes through a `FocusNode`, which the app holds and the field
carries:

```dart
final email = FocusNode();

TextField(focusNode: email, decoration: const InputDecoration(labelText: 'Email'))

// Somewhere in a handler, inside setState:
email.requestFocus();   // put the caret here and open the keyboard
email.unfocus();        // give the keyboard back
```

Unlike Flutter's `FocusNode`, this one is not a live object the renderer talks
to: the tree is all that crosses, so each call bumps a version the field
carries, and a renderer acts on a version it has not seen. That is deliberate -
"focused" as a *state* would take the caret back every time the app re-rendered
for an unrelated reason. A node nobody has called yet asks for nothing.

## Flutter's `Form`

```dart
class _LoginState extends State<Login> {
  final _formKey = GlobalKey<FormState>();
  String _email = '';

  void _submit() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;   // shows every field's error
    form.save();                    // calls each onSaved
    debugPrint('signing in $_email');
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _formKey,
        child: Column(children: [
          TextFormField(
            decoration: const InputDecoration(labelText: 'Email'),
            keyboardType: TextInputType.emailAddress,
            validator: (value) =>
                value == null || !value.contains('@') ? 'Enter an email' : null,
            onSaved: (value) => _email = value ?? '',
          ),
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'Role'),
            items: const [
              DropdownMenuItem(value: 'guest', child: Text('Guest')),
              DropdownMenuItem(value: 'host', child: Text('Host')),
            ],
            onChanged: (value) {},
            validator: (value) => value == null ? 'Choose one' : null,
          ),
          ElevatedButton(onPressed: _submit, child: const Text('Sign in')),
        ]),
      );
}
```

`Form`, `FormState` (`validate`, `save`, `reset`), `FormField<T>` for a field
of your own, `TextFormField`, `DropdownButtonFormField` and
`AutovalidateMode` are Flutter's, with Flutter's signatures. A dropdown is the
platform's own menu, and `showDatePicker` / `showTimePicker` open the
platform's own pickers - in the device's language, whatever `locale` they are
passed.

## The framework's form model

For validation that is more than a function per field - async checks, a field
that depends on another, undo - build a `FormModel` and bind each field to a
`ModelTextFormField`. Three steps.

### 1. Build the form

`FormBuilder` has typed helpers plus a general `addTextField`:

```dart
final form = (FormBuilder()
      ..addTextField(
        name: 'name',
        label: 'Name',
        required: true,
        validators: [MinLengthValidator(2)],
      )
      ..addEmailField(name: 'email')
      ..addPasswordField(name: 'password'))
    .build();
```

| Builder | Field it adds |
| --- | --- |
| `addTextField(name:, label:, hint:, required:, initialValue:, validators:)` | a general field |
| `addEmailField(name:, label:, required:)` | email + `EmailValidator`, required |
| `addPasswordField(name:, ...)` | obscured + `PasswordValidator` |
| `addPhoneField(name:, ...)` | a phone field with `PhoneValidator` |

### 2. Bind the fields

`ModelTextFormField(field:)` renders the field's value, label, hint and validation
error, reports edits back, and validates on submit (and on blur by default). It
rebuilds itself when a validator reports an error, so you do not have to.

```dart
Column(children: [
  ModelTextFormField(field: form.getField('name')!),
  ModelTextFormField(field: form.getField('email')!),
  ModelTextFormField(field: form.getField('password')!),
  ElevatedButton(onPressed: _submit, child: const Text('Sign up')),
]);
```

### 3. Validate and read

```dart
Future<void> _submit() async {
  if (await form.validate()) {
    final data = form.values;          // { 'name': 'Ada', 'email': ... }
    await api.signUp(data);
  }
  // On failure each field already shows its error - ModelTextFormField saw it.
}
```

`form.submit(onValid)` is the same in one call - validate everything, show
every error, and run the work only if there is nothing to show - and
`form.firstInvalid` names the field to send the user to.

Other `FormModel` members: `getField(name)`, `values`, `isValid`,
`validate()`, `reset()`, and `onChange` (a stream of the whole value map).
After `reset()`, rebuild so the bound fields pick the cleared values back up.

## Validators

Compose them in a field's `validators:` list; `required:` is checked first.

| Validator | Checks |
| --- | --- |
| `RequiredValidator()` | non-empty (or use `required: true`) |
| `EmailValidator()` | a valid email address |
| `MinLengthValidator(n)` / `MaxLengthValidator(n)` | length bounds |
| `PasswordValidator()` | password strength rules |
| `PhoneValidator()` | a phone number |
| `UrlValidator()` | a URL |
| `PatternValidator(regExp)` | a custom regular expression |
| `MatchValidator(() => other.value)` | equals another field (confirm password) |

## A complete sign-up form

```dart
import 'package:dart_not_native/widgets.dart';

class SignUp extends StatefulWidget {
  const SignUp({super.key});
  @override
  State<SignUp> createState() => _SignUpState();
}

class _SignUpState extends State<SignUp> {
  late final FormModel form = (FormBuilder()
        ..addTextField(name: 'name', label: 'Name', required: true)
        ..addEmailField(name: 'email')
        ..addPasswordField(name: 'password'))
      .build();

  String status = '';

  Future<void> _submit() async {
    if (await form.validate()) {
      setState(() => status = 'Welcome, ${form.values['name']}!');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const AppBar(title: Text('Sign up')),
        // A Scaffold's body does not scroll, so a form that may be taller
        // than the window - or than what the keyboard leaves of it - goes in
        // a scroller.
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            ModelTextFormField(field: form.getField('name')!),
            ModelTextFormField(field: form.getField('email')!),
            ModelTextFormField(field: form.getField('password')!),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _submit, child: const Text('Sign up')),
            Text(status),
          ]),
        ),
      );
}
```

The text-input showcase (`lib/examples/apps/textinput_showcase_app.dart`) shows
the raw `TextField` variations, and the sign-up example
(`lib/examples/apps/signup_form_app.dart`) is the form model on a whole
screen: four fields that depend on each other, a submit, and the caret sent to
the first field that needs attention.
