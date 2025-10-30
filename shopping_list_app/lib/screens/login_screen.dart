import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin});

  final void Function(String userId, String password) onLogin;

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

  Future<void> _submit() async {
    if (_isChecking) return;

    final username = _nameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty) {
      setState(() {
        _errorText = 'Please enter a username.';
      });
      return;
    }
    if (password.isEmpty) {
      setState(() {
        _errorText = 'Please enter a password.';
      });
      return;
    }

    setState(() {
      _errorText = null;
      _isChecking = true;
    });

    final url = Uri.https(
      'csc322a-fa25-man-default-rtdb.firebaseio.com',
      'users/$username.json',
    );

    try {
      final response = await http.get(url);

      if (_isSignUp) {
        if (response.statusCode >= 400) {
          setState(() {
            _errorText = 'Could not create account. Please try again.';
          });
          return;
        }
        if (response.body != 'null') {
          setState(() {
            _errorText = 'Username already exists.';
          });
          return;
        }

        final createResponse = await http.put(
          url,
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'password': password}),
        );

        if (createResponse.statusCode >= 400) {
          setState(() {
            _errorText = 'Could not create account. Please try again.';
          });
          return;
        }

        widget.onLogin(username, password);
        return;
      }

      if (response.statusCode >= 400 || response.body == 'null') {
        setState(() {
          _errorText = 'Invalid username or password.';
        });
        return;
      }

      final decoded = json.decode(response.body);
      if (decoded is! Map<String, dynamic>) {
        setState(() {
          _errorText = 'Invalid username or password.';
        });
        return;
      }

      final storedPassword = decoded['password']?.toString();

      if (storedPassword == null || storedPassword != password) {
        setState(() {
          _errorText = 'Invalid username or password.';
        });
        return;
      }

      widget.onLogin(username, password);
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorText = _isSignUp
              ? 'Could not create account. Please try again.'
              : 'Could not verify credentials. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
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
