import 'package:flutter/material.dart';
import 'package:shopping_list_app/models/person.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.accountId,
    required this.initialName,
    this.initialPassword = '',
  });

  final String accountId;
  final String initialName;
  final String initialPassword;

  @override
  State<StatefulWidget> createState() {
    return _ProfileScreenState();
  }
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late var _enteredName = widget.initialName;
  late var _enteredPassword = widget.initialPassword;

  var _isSending = false;
  var _editedUser = false;
  var _editedPassword = false;

  void _saveEdits() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() {
        _isSending = true;
      });

      if (!context.mounted) {
        return;
      }
      final updatedPassword = _editedPassword ? _enteredPassword : null;
      Navigator.of(
        context,
      ).pop(
        Person(
          id: widget.accountId,
          name: _enteredName,
          password: updatedPassword,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                initialValue: widget.initialName,
                maxLength: 50,
                decoration: const InputDecoration(label: Text('Name')),
                validator: (value) {
                  if (value == null ||
                      value.isEmpty ||
                      value.trim().length <= 1 ||
                      value.trim().length > 50) {
                    return 'Must be between 1 and 50 characters.';
                  }
                  return null;
                },
                onChanged: (value) => {
                  setState(() {
                    _editedUser = true;
                  }),
                },
                onSaved: (value) {
                  _enteredName = value!.trim();
                },
              ),
              TextFormField(
                maxLength: 50,
                decoration: const InputDecoration(label: Text('New Password')),
                validator: (value) {
                  if (_editedPassword) {
                    if (value == null ||
                        value.isEmpty ) {
                      return 'Must have password.';
                    }
                  }
                  return null;
                },
                onChanged: (value) => {
                  setState(() {
                    _editedPassword = true;
                  }),
                },
                onSaved: (value) {
                  if (_editedPassword) {
                    _enteredPassword = value ?? '';
                  }
                },
              ),

              const SizedBox(height: 12),
              if (_editedUser || _editedPassword)
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSending
                          ? null
                          : () {
                              _formKey.currentState!.reset();
                              setState(() {
                                _editedUser = false;
                                _editedPassword = false;
                                _enteredName = widget.initialName;
                                _enteredPassword = widget.initialPassword;
                              });
                            },
                      child: Text('Reset'),
                    ),
                    ElevatedButton(
                      onPressed: _isSending ? null : _saveEdits,
                      child: _isSending
                          ? SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(),
                            )
                          : Text('Save edits'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
