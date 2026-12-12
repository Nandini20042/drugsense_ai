class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String photoUrl;
  final DateTime joinedDate;
  final String role;
  final DateTime? lastLogin;
  final DateTime? lastSeen;
  final String apiEndpoint;
  final bool useMockMode;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl = '',
    required this.joinedDate,
    this.role = 'user',
    this.lastLogin,
    this.lastSeen,
    this.apiEndpoint = '',
    this.useMockMode = true,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    DateTime? joinedDate,
    String? role,
    DateTime? lastLogin,
    DateTime? lastSeen,
    String? apiEndpoint,
    bool? useMockMode,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      joinedDate: joinedDate ?? this.joinedDate,
      role: role ?? this.role,
      lastLogin: lastLogin ?? this.lastLogin,
      lastSeen: lastSeen ?? this.lastSeen,
      apiEndpoint: apiEndpoint ?? this.apiEndpoint,
      useMockMode: useMockMode ?? this.useMockMode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'joinedDate': joinedDate.toIso8601String(),
      'role': role,
      'lastLogin': lastLogin?.toIso8601String(),
      'lastSeen': lastSeen?.toIso8601String(),
      'apiEndpoint': apiEndpoint,
      'useMockMode': useMockMode,
    };
  }

  factory UserModel.fromMap(Map<dynamic, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? '',
      photoUrl: map['photoUrl'] as String? ?? '',
      joinedDate: map['joinedDate'] != null
          ? DateTime.parse(map['joinedDate'] as String)
          : DateTime.now(),
      role: map['role'] as String? ?? 'user',
      lastLogin: map['lastLogin'] != null
          ? DateTime.tryParse(map['lastLogin'] as String)
          : null,
      lastSeen: map['lastSeen'] != null
          ? DateTime.tryParse(map['lastSeen'] as String)
          : null,
      apiEndpoint: map['apiEndpoint'] as String? ?? '',
      useMockMode: map['useMockMode'] as bool? ?? true,
    );
  }
}
