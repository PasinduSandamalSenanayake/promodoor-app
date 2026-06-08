import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // <-- 1. New import

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // <-- 2. Firestore instance

  // --- NEW: Helper method to create the Firestore Document ---
  Future<void> _createUserDocument(User user, String firstName, String lastName) async {
    final userDoc = _firestore.collection('users').doc(user.uid);
    final docSnapshot = await userDoc.get();

    // Only create the document if it doesn't already exist (prevents overwriting on returning logins)
    if (!docSnapshot.exists) {
      await userDoc.set({
        'uid': user.uid,
        'firstName': firstName,
        'lastName': lastName,
        'email': user.email,
        'settings': {
          'focus': 1260,        // 21 mins in seconds
          'revision': 240,      // 4 mins in seconds
          'break': 300,         // 5 mins in seconds
          'longRevision': 1200, // 20 mins in seconds
          'longBreak': 1800,    // 30 mins in seconds
          'autoAdjustment': true,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // --- UPDATED: Sign Up with Email ---
  Future<UserCredential?> signUpWithEmail(String firstName, String lastName, String email, String password) async {
    try {
      UserCredential cred = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password
      );

      // If successful, create the Firestore document
      if (cred.user != null) {
        await _createUserDocument(cred.user!, firstName, lastName);
      }

      return cred;
    } catch (e) {
      print("Sign Up Error: $e");
      return null;
    }
  }

  // --- UPDATED: Sign In with Google ---
  Future<UserCredential?> signInWithGoogle() async {
    try {
      await _googleSignIn.initialize();
      final GoogleSignInAccount? googleUser = await _googleSignIn.authenticate();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final clientAuth = await googleUser.authorizationClient.authorizeScopes(['email', 'profile']);

      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: clientAuth.accessToken,
      );

      UserCredential cred = await _auth.signInWithCredential(credential);

      // If successful, extract Google name and create the Firestore document
      if (cred.user != null) {
        // Google provides one full 'displayName', so we split it into first and last
        List<String> names = (cred.user!.displayName ?? 'User').split(' ');
        String fName = names.isNotEmpty ? names.first : 'User';
        String lName = names.length > 1 ? names.sublist(1).join(' ') : '';

        await _createUserDocument(cred.user!, fName, lName);
      }

      return cred;
    } catch (e) {
      print("Error during Google Sign In: $e");
      return null;
    }
  }

  // Sign In (Existing account) - No changes needed here
  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
          email: email,
          password: password
      );
    } catch (e) {
      print("Sign In Error: $e");
      return null;
    }
  }

  // Sign Out - No changes needed here
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      print("Error signing out: $e");
    }
  }
}