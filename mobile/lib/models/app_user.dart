// Layer:   Model
// Purpose: The signed-in user.

class AppUser {
  const AppUser({required this.uid, required this.email, required this.displayName});

  final String uid;
  final String email;
  final String displayName;

  String get firstName => displayName.split(' ').first;
}
