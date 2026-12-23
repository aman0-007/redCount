import 'package:blood_donor/features/hospitals/presentation/hospital_home_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:blood_donor/features/auth/presentation/welcome_page.dart';
import 'package:blood_donor/features/home/presentation/donor_shell.dart';
import 'package:blood_donor/features/auth/data/authentication.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await SharedPreferences.getInstance();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  void initState() {
    super.initState();
    checkUserLoginStatus();
  }

  Future<void> fetchUserData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      DocumentSnapshot<Map<String, dynamic>> userData = await FirebaseFirestore
          .instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (userData.exists) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userId', user.uid);
        await prefs.setString('name', userData['name'] ?? '');
        await prefs.setString('gender', userData['gender'] ?? '');
        await prefs.setString('email', userData['email'] ?? '');
        await prefs.setString('phone', userData['phone'] ?? '');
        await prefs.setString('dob', userData['dob'] ?? '');
        await prefs.setString(
            'lifeSaved',
            (userData['lifeSaved'] ?? '')
                .toString()); // Convert number to string
        await prefs.setString('bloodGroup', userData['BloodGroup'] ?? '');
      }
    }
  }

  Future<void> checkUserLoginStatus() async {
    // Simulating a delay for demonstration purposes
    await Future.delayed(const Duration(seconds: 2));

    final Authentication auth = Authentication();

    // Check Firebase authentication state
    User? user = auth.getCurrentUser();
    if (user != null) {
      // User is authenticated, check Firestore for donor status
      final docRef =
          FirebaseFirestore.instance.collection('donors').doc(user.uid);
      final docSnapshot = await docRef.get();

      // Navigate based on donor status
      if (docSnapshot.exists) {
        await fetchUserData();
        // If the document exists, navigate to Bottomnavigationpage
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const Bottomnavigationpage()),
        );
      } else {
        // If the document does not exist, navigate to Hospitaldashboard
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const Hospitaldashboard()),
        );
      }
    } else {
      // User not authenticated, navigate to login page
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AccountOptionPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Center(child: Image.asset('assets/blood_drop.png')),
            const SizedBox(height: 20),
            const Text(
              'Blood Help',
              style: TextStyle(
                fontFamily: 'YesevaOne',
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Together WE SAVE People',
              style: TextStyle(
                fontFamily: 'OpenSans',
                fontSize: 14,
                fontStyle: FontStyle.italic,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
