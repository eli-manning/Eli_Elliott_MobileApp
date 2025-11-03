import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin});

  final void Function(String accountId, String username, String password)
      onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _errorText;
  var _isChecking = false;
  var _isSignUp = false;

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  static const _firebaseHost = 'csc322a-fa25-man-default-rtdb.firebaseio.com';

  Future<void> _submit() async {
    if (_isChecking) return;

    final username = _nameController.text.trim();
    final password = _passwordController.text;

    final validationError = _validateInputs(username, password);
    if (validationError != null) {
      _setError(validationError);
      return;
    }

    _setError(null);
    _setLoading(true);

    try {
      if (_isSignUp) {
        await _handleSignUp(username, password);
      } else {
        await _handleLogin(username, password);
      }
    } catch (_) {
      _setError(_isSignUp
          ? 'Could not create account. Please try again.'
          : 'Could not verify credentials. Please try again.');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _handleSignUp(String username, String password) async {
    final users = await _loadUsers();
    if (_findUser(users, username) != null) {
      _setError('Username already exists.');
      return;
    }

    final accountId = const Uuid().v4();
    final response = await http.put(
      _userDocumentUri(accountId),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'name': username,
        'password': password,
        'items': {},
      }),
    );

    if (response.statusCode >= 400) {
      _setError('Could not create account. Please try again.');
      return;
    }

    widget.onLogin(accountId, username, password);
  }

  Future<void> _handleLogin(String username, String password) async {
    final users = await _loadUsers();
    if (users.isEmpty) {
      _setError('Invalid username or password.');
      return;
    }

    final entry = _findUser(users, username);
    if (entry == null) {
      _setError('Invalid username or password.');
      return;
    }

    final accountId = entry.key;
    final userData = entry.value;
    final storedPassword = userData['password']?.toString();
    if (storedPassword == null || storedPassword != password) {
      _setError('Invalid username or password.');
      return;
    }

    final storedName = userData['name']?.toString() ?? username;
    widget.onLogin(accountId, storedName, password);
  }

  Future<Map<String, dynamic>> _loadUsers() async {
    final response = await http.get(_usersCollectionUri());
    if (response.statusCode >= 400 || response.body == 'null') {
      return {};
    }
    final decoded = json.decode(response.body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return {};
  }

  MapEntry<String, Map<String, dynamic>>? _findUser(
      Map<String, dynamic> users, String name) {
    for (final entry in users.entries) {
      final value = entry.value;
      if (value is Map<String, dynamic>) {
        final entryName =
            value['name']?.toString() ?? value['username']?.toString() ?? '';
        if (entryName.trim() == name) {
          return MapEntry(entry.key, value);
        }
      }
    }
    return null;
  }

  Uri _usersCollectionUri() =>
      Uri.https(_firebaseHost, 'users.json');

  Uri _userDocumentUri(String key) =>
      Uri.https(_firebaseHost, 'users/$key.json');

  String? _validateInputs(String username, String password) {
    if (username.isEmpty) {
      return 'Please enter a username.';
    }
    if (password.isEmpty) {
      return 'Please enter a password.';
    }
    return null;
  }

  void _setError(String? message) {
    if (!mounted) return;
    setState(() {
      _errorText = message;
    });
  }

  void _setLoading(bool value) {
    if (!mounted) return;
    setState(() {
      _isChecking = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isSignUp ? 'Create account' : 'Sign in')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.done,
              enabled: !_isChecking,
              onSubmitted: (_) => _submit(),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() {
                    _errorText = null;
                  });
                }
              },
              decoration: InputDecoration(
                labelText: 'Username',
                hintText: 'e.g. alice',
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              textInputAction: TextInputAction.done,
              enabled: !_isChecking,
              onSubmitted: (_) => _submit(),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() {
                    _errorText = null;
                  });
                }
              },
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Password',
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isChecking ? null : _submit,
              child: _isChecking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isSignUp ? 'Create account' : 'Continue'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isChecking
                  ? null
                  : () {
                      setState(() {
                        _isSignUp = !_isSignUp;
                        _errorText = null;
                      });
                    },
              child: Text(
                _isSignUp
                    ? 'Have an account? Sign in'
                    : 'Need an account? Sign up',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
