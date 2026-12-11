import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ---------------------------------------------------------------------------
// HallBite — shared data layer.
// Mirrors the website (js/app.js) exactly: same Firestore collections, same
// field names, same rules-driven behaviour, so the app and the website read
// and write the SAME data in the HallBite project.
//   users/{uid}      { name, studentId, hall, email, role, createdAt }
//   tokens/{tokenId} { tokenId, ownerUid, studentId, studentName, hall,
//                      mealType, price, date, status, paymentMethod,
//                      paymentStatus, createdAt, usedAt }
//   halls/{code}     { name, lunchPrice, dinnerPrice, active }
//   payments/{id}    { ownerUid, studentId, tokenId, amount, method, status,
//                      gatewayRef, createdAt }
// ---------------------------------------------------------------------------

const List<String> kHalls = ['BSMRH', 'JAMH', 'SJRH', 'AKBH', 'SJJIH'];
const int kDefaultLunchPrice = 50;
const int kDefaultDinnerPrice = 60;

String taka(num n) => '৳${n.round()}';

String dateStr(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String todayStr() => dateStr(DateTime.now());

/// Same ID shape as the website: HFT-YYYYMMDD-<time+random suffix>.
/// High-entropy, generated with NO Firestore read (the rules deny a student
/// reading a not-yet-existing token doc), then double-checked with an
/// owner-scoped query in [Db.buyToken].
String tokenIdCandidate(String date) {
  final stamp = date.replaceAll('-', '');
  final ms = DateTime.now().millisecondsSinceEpoch.toString();
  final suffix =
      ms.substring(ms.length - 6) + (1000 + Random().nextInt(9000)).toString();
  return 'HFT-$stamp-$suffix';
}

class AppUser {
  final String uid;
  final String name;
  final String studentId;
  final String hall;
  final String email;
  final String role; // "student" | "admin"
  const AppUser({
    required this.uid,
    required this.name,
    required this.studentId,
    required this.hall,
    required this.email,
    required this.role,
  });

  factory AppUser.fromDoc(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return AppUser(
      uid: doc.id,
      name: (d['name'] ?? '') as String,
      studentId: (d['studentId'] ?? '') as String,
      hall: (d['hall'] ?? 'BSMRH') as String,
      email: (d['email'] ?? '') as String,
      role: (d['role'] ?? 'student') as String,
    );
  }

  bool get isAdmin => role == 'admin';
}

class HallInfo {
  final String code;
  final int lunchPrice;
  final int dinnerPrice;
  const HallInfo(this.code, this.lunchPrice, this.dinnerPrice);
  int priceFor(String meal) => meal == 'lunch' ? lunchPrice : dinnerPrice;
}

class MealToken {
  final String tokenId;
  final String ownerUid;
  final String studentId;
  final String studentName;
  final String hall;
  final String mealType; // "lunch" | "dinner"
  final int price;
  final String date; // meal date, YYYY-MM-DD
  final String status; // "unused" | "used" | "pending"
  final String paymentMethod; // "online" | "manual"
  final String paymentStatus; // "paid" | "pending"
  final String createdAt;
  final String? usedAt;

  const MealToken({
    required this.tokenId,
    required this.ownerUid,
    required this.studentId,
    required this.studentName,
    required this.hall,
    required this.mealType,
    required this.price,
    required this.date,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.createdAt,
    required this.usedAt,
  });

  factory MealToken.fromDoc(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return MealToken(
      tokenId: (d['tokenId'] ?? doc.id) as String,
      ownerUid: (d['ownerUid'] ?? '') as String,
      studentId: (d['studentId'] ?? '') as String,
      studentName: (d['studentName'] ?? '') as String,
      hall: (d['hall'] ?? '') as String,
      mealType: (d['mealType'] ?? 'lunch') as String,
      price: (d['price'] is num) ? (d['price'] as num).toInt() : 0,
      date: (d['date'] ?? '') as String,
      status: (d['status'] ?? 'unused') as String,
      paymentMethod: (d['paymentMethod'] ?? 'manual') as String,
      paymentStatus: (d['paymentStatus'] ?? 'pending') as String,
      createdAt: (d['createdAt'] ?? '') as String,
      usedAt: d['usedAt'] as String?,
    );
  }

  bool get isPaid => paymentStatus == 'paid';
  bool get isUnpaid => paymentStatus != 'paid' || status == 'pending';
}

/// Parse an ISO createdAt written by EITHER client. The website writes
/// UTC ("...Z"); older app versions wrote LOCAL time with no zone.
/// DateTime.parse understands both, so ALWAYS sort and display through
/// these helpers — never by raw string comparison, which mixes the two
/// formats up and groups chat messages by sender instead of by time.
DateTime parseCreated(String s) {
  try {
    return DateTime.parse(s);
  } catch (_) {
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

/// Local "2026-11-22" for display.
String localDateLabel(String iso) {
  final t = parseCreated(iso).toLocal();
  return '${t.year}-${_two(t.month)}-${_two(t.day)}';
}

/// Local "2026-11-22 21:40" for display.
String localTimeLabel(String iso) {
  final t = parseCreated(iso).toLocal();
  return '${localDateLabel(iso)} ${_two(t.hour)}:${_two(t.minute)}';
}

class Notice {
  final String id;
  final String message;
  final String authorName;
  final String createdAt; // ISO string

  const Notice({
    required this.id,
    required this.message,
    required this.authorName,
    required this.createdAt,
  });

  factory Notice.fromDoc(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return Notice(
      id: doc.id,
      message: (d['message'] ?? '') as String,
      authorName: (d['authorName'] ?? 'Admin') as String,
      createdAt: (d['createdAt'] ?? '') as String,
    );
  }

  /// "2026-11-22" (local) from the ISO createdAt, for display.
  String get dateLabel => localDateLabel(createdAt);
}

/// One message in a student ↔ admin conversation thread. Every message
/// carries the STUDENT's uid as [studentUid] (the thread key); who
/// actually wrote it is [senderUid] / [senderRole].
class ChatMessage {
  final String id;
  final String studentUid;
  final String studentName;
  final String studentId;
  final String hall;
  final String senderUid;
  final String senderRole; // 'student' | 'admin'
  final String senderName;
  final String text;
  final String createdAt; // ISO string

  const ChatMessage({
    required this.id,
    required this.studentUid,
    required this.studentName,
    required this.studentId,
    required this.hall,
    required this.senderUid,
    required this.senderRole,
    required this.senderName,
    required this.text,
    required this.createdAt,
  });

  factory ChatMessage.fromDoc(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return ChatMessage(
      id: doc.id,
      studentUid: (d['studentUid'] ?? '') as String,
      studentName: (d['studentName'] ?? '') as String,
      studentId: (d['studentId'] ?? '') as String,
      hall: (d['hall'] ?? '') as String,
      senderUid: (d['senderUid'] ?? '') as String,
      senderRole: (d['senderRole'] ?? 'student') as String,
      senderName: (d['senderName'] ?? '') as String,
      text: (d['text'] ?? '') as String,
      createdAt: (d['createdAt'] ?? '') as String,
    );
  }

  bool get fromStudent => senderRole == 'student';

  /// "2026-11-22 21:40" (local) from the ISO createdAt, for display.
  String get timeLabel => localTimeLabel(createdAt);
}

class Db {
  static FirebaseFirestore get fs => FirebaseFirestore.instance;
  static FirebaseAuth get auth => FirebaseAuth.instance;

  static Future<AppUser?> fetchProfile(String uid) async {
    final doc = await fs.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromDoc(doc);
  }

  /// Registration is ALWAYS a student (same rule as the website — an admin
  /// is only ever made by changing `role` in the Firebase Console).
  static Future<AppUser> registerStudent({
    required String name,
    required String studentId,
    required String hall,
    required String email,
    required String password,
  }) async {
    final cred = await auth.createUserWithEmailAndPassword(
        email: email, password: password);
    final uid = cred.user!.uid;
    final profile = <String, dynamic>{
      'name': name,
      'studentId': studentId,
      'hall': hall,
      'email': email,
      'role': 'student',
      'createdAt': DateTime.now().toIso8601String(),
    };
    await fs.collection('users').doc(uid).set(profile);
    return AppUser(
        uid: uid,
        name: name,
        studentId: studentId,
        hall: hall,
        email: email,
        role: 'student');
  }

  /// Sign in, then route by the Firestore role — the chosen panel must match
  /// the account's real role, exactly like the website.
  static Future<AppUser> signIn({
    required String email,
    required String password,
    required String wantRole,
  }) async {
    final cred =
        await auth.signInWithEmailAndPassword(email: email, password: password);
    final profile = await fetchProfile(cred.user!.uid);
    if (profile == null) {
      await auth.signOut();
      throw 'No profile was found for this account. Students: register first. Admins: a users/{uid} document must be created in the Firebase Console.';
    }
    if (profile.role != wantRole) {
      await auth.signOut();
      throw profile.isAdmin
          ? 'This is an ADMIN account — please use Admin Login.'
          : 'This is a STUDENT account — please use Student Login.';
    }
    return profile;
  }

  static Future<Map<String, HallInfo>> loadHalls() async {
    final out = <String, HallInfo>{
      for (final h in kHalls)
        h: HallInfo(h, kDefaultLunchPrice, kDefaultDinnerPrice)
    };
    final snap = await fs.collection('halls').get();
    for (final d in snap.docs) {
      if (!out.containsKey(d.id)) continue;
      final data = d.data();
      out[d.id] = HallInfo(
        d.id,
        (data['lunchPrice'] is num)
            ? (data['lunchPrice'] as num).toInt()
            : kDefaultLunchPrice,
        (data['dinnerPrice'] is num)
            ? (data['dinnerPrice'] as num).toInt()
            : kDefaultDinnerPrice,
      );
    }
    return out;
  }

  /// First admin run seeds the 5 halls if the collection is empty
  /// (identical to the website).
  static Future<void> seedHallsIfEmpty(AppUser user) async {
    if (!user.isAdmin) return;
    final snap = await fs.collection('halls').limit(1).get();
    if (snap.docs.isNotEmpty) return;
    final batch = fs.batch();
    for (final h in kHalls) {
      batch.set(fs.collection('halls').doc(h), {
        'name': h,
        'lunchPrice': kDefaultLunchPrice,
        'dinnerPrice': kDefaultDinnerPrice,
        'active': true,
      });
    }
    await batch.commit();
  }

  /// Buy a token. Returns the created token.
  /// Throws a String message for user-facing errors (e.g. duplicate).
  static Future<MealToken> buyToken({
    required AppUser user,
    required String meal, // "lunch" | "dinner"
    required String date,
    required String method, // "online" | "manual"
  }) async {
    final halls = await loadHalls();
    final price = (halls[user.hall] ??
            const HallInfo('BSMRH', kDefaultLunchPrice, kDefaultDinnerPrice))
        .priceFor(meal);

    // One token per student / meal / date.
    final dup = await fs
        .collection('tokens')
        .where('ownerUid', isEqualTo: user.uid)
        .where('mealType', isEqualTo: meal)
        .where('date', isEqualTo: date)
        .get();
    if (dup.docs.isNotEmpty) {
      throw 'You already have a $meal token for $date. Check My Tokens.';
    }

    final paymentStatus = method == 'online' ? 'paid' : 'pending';
    final status = method == 'online' ? 'unused' : 'pending';
    final nowIso = DateTime.now().toUtc().toIso8601String();

    MealToken? token;
    for (var attempt = 0; attempt < 10 && token == null; attempt++) {
      final candidate = tokenIdCandidate(date);
      // Owner-scoped existence check — allowed by the rules (a direct doc
      // get() on a missing doc is denied for students).
      final clash = await fs
          .collection('tokens')
          .where('ownerUid', isEqualTo: user.uid)
          .where('tokenId', isEqualTo: candidate)
          .get();
      if (clash.docs.isNotEmpty) continue;
      final data = <String, dynamic>{
        'tokenId': candidate,
        'ownerUid': user.uid,
        'studentId': user.studentId,
        'studentName': user.name,
        'hall': user.hall,
        'mealType': meal,
        'price': price,
        'date': date,
        'status': status,
        'paymentMethod': method,
        'paymentStatus': paymentStatus,
        'createdAt': nowIso,
        'usedAt': null,
      };
      await fs.collection('tokens').doc(candidate).set(data);
      token = MealToken(
        tokenId: candidate,
        ownerUid: user.uid,
        studentId: user.studentId,
        studentName: user.name,
        hall: user.hall,
        mealType: meal,
        price: price,
        date: date,
        status: status,
        paymentMethod: method,
        paymentStatus: paymentStatus,
        createdAt: nowIso,
        usedAt: null,
      );
    }
    if (token == null) {
      throw 'Could not generate a unique Token ID — please try again.';
    }
    await fs.collection('payments').add({
      'ownerUid': user.uid,
      'studentId': user.studentId,
      'tokenId': token.tokenId,
      'amount': price,
      'method': method,
      'status': paymentStatus,
      'gatewayRef': method == 'online'
          ? 'SIMULATED-SSL-${DateTime.now().millisecondsSinceEpoch}'
          : 'MANUAL',
      'createdAt': nowIso,
    });
    return token;
  }

  static Stream<List<MealToken>> myTokens(String uid) {
    return fs
        .collection('tokens')
        .where('ownerUid', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(MealToken.fromDoc).toList();
      list.sort((a, b) =>
          parseCreated(b.createdAt).compareTo(parseCreated(a.createdAt)));
      return list;
    });
  }

  static Stream<List<MealToken>> allTokens() {
    return fs.collection('tokens').snapshots().map((snap) {
      final list = snap.docs.map(MealToken.fromDoc).toList();
      list.sort((a, b) =>
          parseCreated(b.createdAt).compareTo(parseCreated(a.createdAt)));
      return list;
    });
  }

  static Stream<List<AppUser>> allStudents() {
    return fs
        .collection('users')
        .where('role', isEqualTo: 'student')
        .snapshots()
        .map((snap) => snap.docs.map(AppUser.fromDoc).toList());
  }

  // -------------------------------------------------------------- Notices
  /// The notice board: every signed-in user (student or admin) can read
  /// it; only admins can post or delete (enforced in firestore.rules).
  static Stream<List<Notice>> notices() {
    return fs.collection('notices').snapshots().map((snap) {
      final list = snap.docs.map(Notice.fromDoc).toList();
      list.sort((a, b) =>
          parseCreated(b.createdAt).compareTo(parseCreated(a.createdAt)));
      return list;
    });
  }

  static Future<void> postNotice({
    required AppUser admin,
    required String message,
  }) async {
    final text = message.trim();
    if (text.isEmpty) throw 'Write the notice message first.';
    await fs.collection('notices').add({
      'message': text,
      'authorUid': admin.uid,
      'authorName': admin.name,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<void> deleteNotice(String id) async {
    await fs.collection('notices').doc(id).delete();
  }

  /// One student's conversation thread with the admins, oldest first.
  /// A student may only ever query their OWN uid here (firestore.rules).
  static Stream<List<ChatMessage>> threadMessages(String studentUid) {
    return fs
        .collection('messages')
        .where('studentUid', isEqualTo: studentUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(ChatMessage.fromDoc).toList();
      list.sort((a, b) =>
          parseCreated(a.createdAt).compareTo(parseCreated(b.createdAt)));
      return list;
    });
  }

  /// Every message in every thread — admin only (the rules deny this
  /// query to students, because it is not scoped to their own uid).
  static Stream<List<ChatMessage>> allMessages() {
    return fs.collection('messages').snapshots().map((snap) {
      final list = snap.docs.map(ChatMessage.fromDoc).toList();
      list.sort((a, b) =>
          parseCreated(a.createdAt).compareTo(parseCreated(b.createdAt)));
      return list;
    });
  }

  /// Send a message. For a student, [studentUid] is their own uid; for an
  /// admin replying, it is the uid of the student whose thread it is, and
  /// the student* fields identify that student in the admin inbox.
  static Future<void> sendMessage({
    required AppUser sender,
    required String studentUid,
    required String studentName,
    required String studentId,
    required String hall,
    required String text,
  }) async {
    final body = text.trim();
    if (body.isEmpty) throw 'Write a message first.';
    if (sender.role != 'admin' && sender.uid != studentUid) {
      throw 'You can only message in your own thread.';
    }
    await fs.collection('messages').add({
      'studentUid': studentUid,
      'studentName': studentName,
      'studentId': studentId,
      'hall': hall,
      'senderUid': sender.uid,
      'senderRole': sender.role,
      'senderName': sender.name,
      'text': body,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<void> approveToken(String tokenId) async {
    await fs
        .collection('tokens')
        .doc(tokenId)
        .update({'status': 'unused', 'paymentStatus': 'paid'});
    final pays = await fs
        .collection('payments')
        .where('tokenId', isEqualTo: tokenId)
        .get();
    final batch = fs.batch();
    for (final d in pays.docs) {
      batch.update(d.reference, {'status': 'paid'});
    }
    if (pays.docs.isNotEmpty) await batch.commit();
  }

  /// Reject = delete the pending token request (same as the website).
  static Future<void> rejectToken(String tokenId) async {
    await fs.collection('tokens').doc(tokenId).delete();
  }

  static Future<void> savePrice(String hall, int lunch, int dinner) async {
    await fs.collection('halls').doc(hall).set({
      'name': hall,
      'lunchPrice': lunch,
      'dinnerPrice': dinner,
      'active': true,
    });
  }

  /// Token verification — ADMIN ONLY. The role is checked at the very start,
  /// before any Firestore read, exactly like the website's hard block:
  /// a student is refused even for their own token.
  static Future<MealToken?> verifyLookup({
    required AppUser user,
    required String tokenId,
  }) async {
    if (!user.isAdmin) {
      throw 'ADMIN ONLY — token verification is done by canteen staff / admins. Students cannot verify tokens.';
    }
    final doc =
        await fs.collection('tokens').doc(tokenId.trim().toUpperCase()).get();
    if (!doc.exists) return null;
    return MealToken.fromDoc(doc);
  }

  static Future<void> markUsed(String tokenId) async {
    await fs.collection('tokens').doc(tokenId).update({
      'status': 'used',
      'usedAt': DateTime.now().toIso8601String(),
    });
  }
}

/// Friendly text for FirebaseAuth errors.
String authErrorText(Object e) {
  if (e is String) return e;
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists — try logging in.';
      case 'weak-password':
        return 'Password is too weak — use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts — wait a bit and try again.';
      case 'network-request-failed':
        return 'Network problem — check your internet connection.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') {
      return 'Permission denied by Firestore. Check that you are signed in with the right account and that your users/{uid} profile doc exists with the right role.';
    }
    return e.message ?? 'Firebase error.';
  }
  return e.toString();
}
