import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool isLogin = true;
  bool obscureText = true;
  bool obscureText2 = true;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  Future<void> signup() async {
    //Debug Check
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Signup button pressed')));
    String email = _emailController.text;
    String password = _passwordController.text;
    String confirmPassword = _confirmPasswordController.text;

    if (!email.contains('@') || !email.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Color.fromARGB(255, 184, 64, 55),
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 10),
              Text('Invalid email address'),
            ],
          ),
        ),
      );
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Color.fromARGB(255, 184, 64, 55),
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 10),
              Text('Passwords do not match'),
            ],
          ),
        ),
      );
      return;
    }

    // Create the account
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      String uid = credential.user!.uid;
      print('User (${credential.user!.email}) created with UID: $uid');

      FirebaseFirestore db = FirebaseFirestore.instance;
      var profile = {
        'email': email,
        'createdAt': DateTime.now(),
        'isAdmin': false,
        'uid': uid,
      };

      await db.collection('users').doc(uid).set(profile);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created successfully!')),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        print('The password provided is too weak.');
      } else if (e.code == 'email-already-in-use') {
        print('The account already exists for that email.');
      }
    } catch (e) {
      print('Error: $e');
    }
  }

  // login
  void login() {

    

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Login button pressed')));
    _emailController.clear();
  }

  // forgot pass
  void forgotPassword() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ForgotPassword button pressed')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'LOGO',
            style: TextStyle(fontSize: 90, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 50),

          // Email field
          TextField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.email),
            ),
          ),
          const SizedBox(height: 7),

          // Password field
          TextField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Password',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock),
              suffixIcon: IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() => obscureText = !obscureText);
                },
              ),
            ),
            obscureText: obscureText,
          ),
          const SizedBox(height: 7),

          // Confirm password only for sign-up
          if (!isLogin)
            TextField(
              controller: _confirmPasswordController,
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(
                    obscureText2 ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() => obscureText2 = !obscureText2);
                  },
                ),
              ),
              obscureText: obscureText2,
            ),

          if (isLogin)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: forgotPassword,
                child: const Text('Forgot Password?'),
              ),
            ),
          const SizedBox(height: 20),

          // Main button
          ElevatedButton(
            onPressed: () => isLogin ? login() : signup(),
            child: Text(isLogin ? 'Login' : 'Sign Up'),
          ),

          // Switch mode
          TextButton(
            onPressed: () => setState(() => isLogin = !isLogin),
            child: Text(
              isLogin
                  ? 'Don\'t Have an Account? Sign Up'
                  : 'Have an Account? Login',
            ),
          ),
        ],
      ),
    );
  }
}
