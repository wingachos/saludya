import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBackend.init();
  runApp(const SaludYaApp());
}

class SaludYaApp extends StatefulWidget {
  const SaludYaApp({super.key});

  @override
  State<SaludYaApp> createState() => _SaludYaAppState();
}

class _SaludYaAppState extends State<SaludYaApp> {
  @override
  Widget build(BuildContext context) {
    const primary = AppColors.primary;

    return ValueListenableBuilder<int>(
      valueListenable: AppState.accessibilityVersion,
      builder: (context, _, child) {
        final highContrast = AppState.highContrast;
        return MaterialApp(
          title: 'SaludYA',
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(
                  1 + (AppState.accessibilityTextSize * 0.08),
                ),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: primary,
              brightness: highContrast ? Brightness.dark : Brightness.light,
              primary: primary,
              secondary: const Color(0xFF10B981),
              surface: highContrast ? Colors.black : Colors.white,
            ),
            scaffoldBackgroundColor: highContrast ? Colors.black : Colors.white,
            fontFamily: 'Roboto',
            useMaterial3: true,
            appBarTheme: AppBarTheme(
              backgroundColor: highContrast ? Colors.black : Colors.white,
              foregroundColor: highContrast ? Colors.white : AppColors.navy,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: highContrast ? const Color(0xFF111111) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE0E7F1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE0E7F1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: primary, width: 1.8),
              ),
            ),
          ),
          home: const WelcomeScreen(),
        );
      },
    );
  }
}

class AppColors {
  static const primary = Color(0xFF1769E0);
  static const gradientBlue = Color(0xFF1769E0);
  static const gradientViolet = Color(0xFF0B4FBA);
  static const navy = Color(0xFF202124);
  static const muted = Color(0xFF777777);
  static const mint = Color(0xFFE2EDFF);
  static const redSoft = Color(0xFFFFD2D7);
  static const yellowSoft = Color(0xFFF3F1B5);
  static const lilac = Color(0xFF0B4FBA);
  static const softBlue = Color(0xFFE8F0FF);
  static const border = Color(0xFFE0E7F1);
  static const appGray = Color(0xFFF5F5F5);
}

String _localDateKey(DateTime value) {
  final local = DateTime(value.year, value.month, value.day);
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

String _formatLocalLongDate(DateTime value) {
  const weekdays = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  const months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  final local = DateTime(value.year, value.month, value.day);
  return '${weekdays[local.weekday - 1]}, ${local.day} de ${months[local.month - 1]}';
}

int _timeToMinutes(String value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})\s?(AM|PM)$').firstMatch(value);
  if (match == null) return 0;
  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final period = match.group(3)!;
  if (period == 'PM' && hour != 12) hour += 12;
  if (period == 'AM' && hour == 12) hour = 0;
  return hour * 60 + minute;
}

class AppState {
  static String currentUserId = '';
  static String userName = 'Paciente SaludYA';
  static String userEmail = '';
  static String userRole = 'patient';
  static String userHeight = '';
  static String userWeight = '';
  static double accessibilityTextSize = 1;
  static bool highContrast = false;
  static final ValueNotifier<int> accessibilityVersion = ValueNotifier(0);
  static final ValueNotifier<List<Doctor>> doctors = ValueNotifier(
    List.of(seedDoctors),
  );
  static final List<Appointment> appointments = [];
  static final Map<String, List<ChatMessage>> chatMessages = {};

  static void setUser(AuthResult result) {
    if (currentUserId != result.uid) AppState.appointments.clear();
    currentUserId = result.uid;
    userName = result.name;
    userEmail = result.email;
    userRole = result.role;
    userHeight = result.height;
    userWeight = result.weight;
  }

  static bool get isAdmin => userRole == 'admin';
  static bool get isDoctor => userRole == 'doctor';

  static Stream<List<Doctor>> doctorsStream() {
    late StreamController<List<Doctor>> controller;
    void emit() => controller.add(List.of(doctors.value));

    controller = StreamController<List<Doctor>>(
      onListen: () {
        emit();
        doctors.addListener(emit);
      },
      onCancel: () => doctors.removeListener(emit),
    );
    return controller.stream;
  }

  static void addDoctor(Doctor doctor) {
    doctors.value = [...doctors.value, doctor];
  }

  static void removeDoctor(String id) {
    doctors.value = doctors.value.where((doctor) => doctor.id != id).toList();
  }

  static List<ChatMessage> messagesForDoctor(String doctorId) {
    return chatMessages.putIfAbsent(doctorId, () => []);
  }

  static void addChatMessage(String doctorId, ChatMessage message) {
    messagesForDoctor(doctorId).add(message);
  }

  static void saveAccessibility({
    required double textSize,
    required bool contrast,
  }) {
    accessibilityTextSize = textSize;
    highContrast = contrast;
    accessibilityVersion.value++;
  }
}

class Doctor {
  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.nextSlot,
    required this.color,
    required this.icon,
    this.photoUrl,
    this.location = 'Consulta privada',
    this.isVerified = true,
  });

  final String id;
  final String name;
  final String specialty;
  final double rating;
  final String nextSlot;
  final Color color;
  final IconData icon;
  final String? photoUrl;
  final String location;
  final bool isVerified;

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'specialty': specialty,
      'rating': rating,
      'nextSlot': nextSlot,
      'photoUrl': photoUrl,
      'location': location,
      'isVerified': isVerified,
    };
  }

  static Doctor fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Doctor(
      id: doc.id,
      name: (data['name'] ?? 'Doctor sin nombre').toString(),
      specialty: (data['specialty'] ?? 'Medicina general').toString(),
      rating: (data['rating'] as num?)?.toDouble() ?? 5,
      nextSlot: (data['nextSlot'] ?? 'Disponible').toString(),
      color: AppColors.primary,
      icon: Icons.person,
      photoUrl: data['photoUrl']?.toString(),
      location: (data['location'] ?? 'Consulta privada').toString(),
      isVerified: data['isVerified'] is bool
          ? data['isVerified'] as bool
          : true,
    );
  }
}

class Appointment {
  Appointment({
    this.id = '',
    required this.doctor,
    this.patientId = '',
    this.patientName = 'Paciente SaludYA',
    this.patientEmail = '',
    required this.date,
    this.dateKey = '',
    required this.time,
    this.timeMinutes = 0,
    required this.reason,
    required this.mode,
    this.status = 'Pendiente',
  });

  final String id;
  final Doctor doctor;
  final String patientId;
  final String patientName;
  final String patientEmail;
  final String date;
  final String dateKey;
  final String time;
  final int timeMinutes;
  final String reason;
  final String mode;
  final String status;

  factory Appointment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Appointment(
      id: doc.id,
      doctor: Doctor(
        id: (data['doctorId'] ?? '').toString(),
        name: (data['doctorName'] ?? 'Doctor').toString(),
        specialty: (data['doctorSpecialty'] ?? 'Medicina general').toString(),
        rating: (data['doctorRating'] as num?)?.toDouble() ?? 5,
        nextSlot: (data['time'] ?? '').toString(),
        color: AppColors.primary,
        icon: Icons.person,
        photoUrl: data['doctorPhotoUrl']?.toString(),
        location: (data['doctorLocation'] ?? 'Consulta privada').toString(),
        isVerified: data['doctorVerified'] is bool
            ? data['doctorVerified'] as bool
            : true,
      ),
      patientId: (data['patientId'] ?? '').toString(),
      patientName: (data['patientName'] ?? 'Paciente SaludYA').toString(),
      patientEmail: (data['patientEmail'] ?? '').toString(),
      date: (data['date'] ?? '').toString(),
      dateKey: (data['dateKey'] ?? '').toString(),
      time: (data['time'] ?? '').toString(),
      timeMinutes: (data['timeMinutes'] as num?)?.toInt() ?? 0,
      reason: (data['reason'] ?? 'Consulta médica').toString(),
      mode: (data['mode'] ?? 'Presencial').toString(),
      status: (data['status'] ?? 'Pendiente').toString(),
    );
  }

  factory Appointment.fromApi(Map<String, dynamic> data) {
    final rawDoctor = data['doctor'];
    final doctorData = rawDoctor is Map<String, dynamic>
        ? rawDoctor
        : <String, dynamic>{};
    final dateKey = (data['appointmentDate'] ?? '').toString();
    final appointmentDate = DateTime.tryParse(dateKey) ?? DateTime.now();
    final time = (data['time'] ?? '').toString();
    return Appointment(
      id: 'pg:${data['id']}',
      doctor: Doctor(
        id: (doctorData['id'] ?? '').toString(),
        name: (doctorData['name'] ?? 'Doctor').toString(),
        specialty: (doctorData['specialty'] ?? 'Medicina general').toString(),
        rating: (doctorData['rating'] as num?)?.toDouble() ?? 5,
        nextSlot: (doctorData['nextSlot'] ?? time).toString(),
        color: AppColors.primary,
        icon: Icons.person,
        photoUrl: doctorData['photoUrl']?.toString(),
        location: (doctorData['location'] ?? 'Consulta privada').toString(),
        isVerified: doctorData['verified'] is bool
            ? doctorData['verified'] as bool
            : true,
      ),
      patientId: (data['patientId'] ?? '').toString(),
      patientName: (data['patientName'] ?? 'Paciente SaludYA').toString(),
      patientEmail: (data['patientEmail'] ?? '').toString(),
      date: _formatLocalLongDate(appointmentDate),
      dateKey: dateKey,
      time: time,
      timeMinutes: _timeToMinutes(time),
      reason: (data['reason'] ?? 'Consulta médica').toString(),
      mode: (data['mode'] ?? 'Presencial').toString(),
      status: (data['status'] ?? 'Pendiente').toString(),
    );
  }
}

const seedDoctors = [
  Doctor(
    id: 'mathias-montenegro',
    name: 'Dr. Mathias Montenegro',
    specialty: 'Medicina general',
    rating: 5,
    nextSlot: 'Disponible 11:15 AM',
    color: Color(0xFF0088FF),
    icon: Icons.person,
    location: 'Miraflores',
  ),
  Doctor(
    id: 'melissa-gambini',
    name: 'Dra. Melissa Gambini',
    specialty: 'Cardiologia',
    rating: 4.8,
    nextSlot: 'Disponible 9:30 AM',
    color: Color(0xFF0088FF),
    icon: Icons.person,
    location: 'San Isidro',
  ),
  Doctor(
    id: 'maria-gonzalez',
    name: 'Dra. Maria Gonzalez',
    specialty: 'Dermatologia',
    rating: 4.9,
    nextSlot: 'Disponible 4:30 PM',
    color: Color(0xFF0088FF),
    icon: Icons.person,
    location: 'Barranco',
  ),
];

class AuthResult {
  const AuthResult({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.height,
    required this.weight,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final String height;
  final String weight;
}

class FirebaseBackend {
  static bool isReady = false;
  static final StreamController<void> _appointmentRefreshEvents =
      StreamController<void>.broadcast();
  static String get _apiBaseUrl => const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://saludya-production-7e14f455.up.railway.app',
  ).trim().replaceFirst(RegExp(r'/+$'), '');

  static Future<http.Response> _apiRequest(
    String method,
    String path, {
    Object? body,
  }) async {
    if (_apiBaseUrl.isEmpty) {
      throw StateError(
        'Falta API_BASE_URL. Configura la URL pública de Railway al compilar la app.',
      );
    }
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Inicia sesión para continuar.');
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('No se pudo validar tu sesión de Firebase.');
    }

    final uri = Uri.parse('$_apiBaseUrl$path');
    final headers = <String, String>{
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };
    final encodedBody = body == null ? null : jsonEncode(body);
    final response = switch (method) {
      'GET' => await http.get(uri, headers: headers),
      'POST' => await http.post(uri, headers: headers, body: encodedBody),
      'PATCH' => await http.patch(uri, headers: headers, body: encodedBody),
      'DELETE' => await http.delete(uri, headers: headers),
      _ => throw ArgumentError.value(method, 'method', 'Método no admitido.'),
    };
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'La API respondió con el código ${response.statusCode}.';
      try {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data['message'] is String) {
          message = data['message'] as String;
        }
      } catch (_) {
        // Conserva el mensaje genérico cuando la API no devuelve JSON.
      }
      throw Exception(message);
    }
    return response;
  }

  static Future<void> init() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      isReady = true;
    } catch (_) {
      isReady = false;
    }
  }

  static Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    if (!isReady) {
      throw Exception(
        'Firebase no esta configurado. No se permite acceso local.',
      );
    }

    final credential = await firebase_auth.FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password);
    final user = credential.user;
    final profile = await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .get();
    final profileData = profile.data() ?? {};
    final storedName = profileData['name']?.toString();
    final storedRole = profileData['role']?.toString();
    final storedHeight = profileData['height']?.toString() ?? '';
    final storedWeight = profileData['weight']?.toString() ?? '';

    final role = switch (storedRole) {
      'admin' => 'admin',
      'doctor' => 'doctor',
      _ => 'patient',
    };

    return AuthResult(
      uid: user.uid,
      name: storedName?.isNotEmpty == true
          ? storedName!
          : (user.displayName?.isNotEmpty == true
                ? user.displayName!
                : _nameFromEmail(email)),
      email: user.email ?? email,
      role: role,
      height: storedHeight,
      weight: storedWeight,
    );
  }

  static Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String height,
    required String weight,
  }) async {
    if (!isReady) {
      throw Exception(
        'Firebase no esta configurado. No se permite registro local.',
      );
    }

    final credential = await firebase_auth.FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);
    await credential.user?.updateDisplayName(name);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(credential.user!.uid)
        .set({
          'name': name,
          'email': email,
          'role': 'patient',
          'height': height,
          'weight': weight,
        });
    return AuthResult(
      uid: credential.user!.uid,
      name: name,
      email: email,
      role: 'patient',
      height: height,
      weight: weight,
    );
  }

  static Stream<List<Doctor>> doctorsStream() {
    if (!isReady) {
      return AppState.doctorsStream();
    }

    return FirebaseFirestore.instance
        .collection('doctors')
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(Doctor.fromFirestore).toList(growable: false),
        );
  }

  static Future<void> addDoctor(Doctor doctor) async {
    if (!isReady || !AppState.isAdmin) {
      throw Exception('Solo un administrador puede agregar doctores.');
    }

    await FirebaseFirestore.instance.collection('doctors').doc(doctor.id).set({
      ...doctor.toFirestore(),
      'userId': doctor.id,
      'isPublished': true,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<String> createDoctorAccount({
    required String name,
    required String email,
    required String password,
    required String specialty,
    required String nextSlot,
    required String location,
    String? photoUrl,
  }) async {
    if (!isReady || !AppState.isAdmin) {
      throw Exception('Solo un administrador puede crear doctores.');
    }

    final secondaryAppName =
        'doctorCreator${DateTime.now().microsecondsSinceEpoch}';
    final secondaryApp = await Firebase.initializeApp(
      name: secondaryAppName,
      options: DefaultFirebaseOptions.currentPlatform,
    );

    try {
      final auth = firebase_auth.FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = credential.user!.uid;
      await credential.user!.updateDisplayName(name);

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'role': 'doctor',
        'phone': '',
        'photoUrl': photoUrl ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      final doctor = Doctor(
        id: uid,
        name: name,
        specialty: specialty,
        rating: 5,
        nextSlot: nextSlot,
        color: AppColors.primary,
        icon: Icons.person,
        photoUrl: photoUrl,
        location: location,
      );
      await addDoctor(doctor);
      await auth.signOut();
      return uid;
    } finally {
      await secondaryApp.delete();
    }
  }

  static Future<void> deleteDoctor(String id) async {
    if (!isReady || !AppState.isAdmin) {
      throw Exception('Solo un administrador puede eliminar doctores.');
    }

    await FirebaseFirestore.instance.collection('doctors').doc(id).delete();
  }

  static Stream<List<Appointment>> patientAppointmentsStream() {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) {
      return Stream.value(List.of(AppState.appointments));
    }
    return _combinedAppointmentsStream(uid: uid, asDoctor: false);
  }

  static Stream<List<Appointment>> doctorAppointmentsStream() {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) return Stream.value(const []);
    return _combinedAppointmentsStream(uid: uid, asDoctor: true);
  }

  static Stream<Doctor?> currentDoctorStream() {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) return Stream.value(null);
    return FirebaseFirestore.instance
        .collection('doctors')
        .doc(uid)
        .snapshots()
        .map((snapshot) => snapshot.exists ? Doctor.fromFirestore(snapshot) : null);
  }

  static List<Appointment> _sortAppointments(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return _sortAppointmentList(snapshot.docs.map(Appointment.fromFirestore));
  }

  static List<Appointment> _sortAppointmentList(
    Iterable<Appointment> values,
  ) {
    final appointments = {for (final value in values) value.id: value}.values.toList();
    appointments.sort((first, second) {
      final dateComparison = first.dateKey.compareTo(second.dateKey);
      if (dateComparison != 0) return dateComparison;
      return first.timeMinutes.compareTo(second.timeMinutes);
    });
    return appointments;
  }

  static Stream<List<Appointment>> _combinedAppointmentsStream({
    required String uid,
    required bool asDoctor,
  }) {
    late final StreamController<List<Appointment>> controller;
    var legacyAppointments = <Appointment>[];
    var postgresAppointments = <Appointment>[];
    StreamSubscription? legacySubscription;
    StreamSubscription? refreshSubscription;
    Timer? refreshTimer;
    var refreshing = false;

    void publish() {
      if (!controller.isClosed) {
        controller.add(
          _sortAppointmentList([...legacyAppointments, ...postgresAppointments]),
        );
      }
    }

    Future<void> refreshPostgres() async {
      if (refreshing || controller.isClosed || _apiBaseUrl.isEmpty) return;
      refreshing = true;
      try {
        final route = asDoctor ? 'doctor' : 'patient';
        final response = await _apiRequest(
          'GET',
          '/api/appointments/$route/${Uri.encodeComponent(uid)}',
        );
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          postgresAppointments = decoded
              .whereType<Map<String, dynamic>>()
              .map(Appointment.fromApi)
              .toList(growable: false);
          publish();
        }
      } catch (error) {
        debugPrint('No se pudieron actualizar las citas de PostgreSQL: $error');
      } finally {
        refreshing = false;
      }
    }

    controller = StreamController<List<Appointment>>(
      onListen: () {
        final field = asDoctor ? 'doctorId' : 'patientId';
        legacySubscription = FirebaseFirestore.instance
            .collection('appointments')
            .where(field, isEqualTo: uid)
            .snapshots()
            .listen(
              (snapshot) {
                legacyAppointments = _sortAppointments(snapshot);
                publish();
              },
              onError: (Object error) =>
                  debugPrint('No se pudieron actualizar las citas históricas: $error'),
            );
        refreshSubscription = _appointmentRefreshEvents.stream.listen(
          (_) => unawaited(refreshPostgres()),
        );
        unawaited(refreshPostgres());
        refreshTimer = Timer.periodic(
          const Duration(seconds: 30),
          (_) => unawaited(refreshPostgres()),
        );
      },
      onCancel: () async {
        refreshTimer?.cancel();
        await legacySubscription?.cancel();
        await refreshSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  static Future<Appointment> createAppointment({
    required Doctor doctor,
    required DateTime localDate,
    required String time,
    required int timeMinutes,
    required String reason,
    required String mode,
  }) async {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) {
      throw Exception('No hay una sesion activa para reservar una cita.');
    }

    final response = await _apiRequest(
      'POST',
      '/api/appointments',
      body: {
        'doctorId': doctor.id,
        'doctorName': doctor.name,
        'specialty': doctor.specialty,
        'rating': doctor.rating,
        'nextSlot': doctor.nextSlot,
        'photoUrl': doctor.photoUrl,
        'location': doctor.location,
        'verified': doctor.isVerified,
        'appointmentDate': _localDateKey(localDate),
        'time': time,
        'reason': reason,
        'mode': mode,
      },
    );
    _appointmentRefreshEvents.add(null);
    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('La API devolvió una cita inválida.');
    }
    return Appointment.fromApi(data);
  }

  static Future<void> updateAppointmentStatus({
    required String appointmentId,
    required String status,
  }) async {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) {
      throw Exception('No hay una sesion activa para actualizar la cita.');
    }

    if (appointmentId.startsWith('pg:')) {
      final id = appointmentId.substring(3);
      await _apiRequest(
        'PATCH',
        '/api/appointments/$id/status',
        body: {'status': status},
      );
      _appointmentRefreshEvents.add(null);
      return;
    }

    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(appointmentId)
        .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
  }

  static Stream<List<ChatConversation>> conversationsStream() {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) {
      return Stream.value(const []);
    }

    return FirebaseFirestore.instance
        .collection('conversations')
        .where('participantIds', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
          final conversations = snapshot.docs
              .map(ChatConversation.fromFirestore)
              .toList(growable: false);
          conversations.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return conversations;
        });
  }

  static Stream<List<ChatMessage>> messagesStream(String conversationId) {
    if (!isReady || conversationId.isEmpty) {
      return Stream.value(const []);
    }

    return FirebaseFirestore.instance
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('sentAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(ChatMessage.fromFirestore)
              .toList(growable: false),
        );
  }

  static Future<String?> ensureConversationForDoctor(Doctor doctor) async {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) {
      return null;
    }

    final conversationId = '${uid}_${doctor.id}';
    final conversationRef = FirebaseFirestore.instance
        .collection('conversations')
        .doc(conversationId);

    await conversationRef.set({
      'patientId': uid,
      'doctorId': doctor.id,
      'participantIds': [uid, doctor.id],
      'appointmentId': '',
      'patientName': AppState.userName,
      'patientEmail': AppState.userEmail,
      'doctorName': doctor.name,
      'doctorSpecialty': doctor.specialty,
      'doctorLocation': doctor.location,
      'doctorPhotoUrl': doctor.photoUrl,
      'status': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final snapshot = await conversationRef.get();
    if (!snapshot.exists || (snapshot.data()?['createdAt'] == null)) {
      await conversationRef.set({
        'patientId': uid,
        'doctorId': doctor.id,
        'participantIds': [uid, doctor.id],
        'appointmentId': '',
        'patientName': AppState.userName,
        'patientEmail': AppState.userEmail,
        'doctorName': doctor.name,
        'doctorSpecialty': doctor.specialty,
        'doctorLocation': doctor.location,
        'doctorPhotoUrl': doctor.photoUrl,
        'lastMessage': '',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'status': 'active',
      }, SetOptions(merge: true));
    }

    return conversationId;
  }

  static Future<void> sendMessage({
    required Doctor doctor,
    required String text,
    String? conversationId,
  }) async {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) {
      throw Exception('No hay una sesion activa para enviar mensajes.');
    }

    final resolvedConversationId =
        conversationId ?? await ensureConversationForDoctor(doctor);
    if (resolvedConversationId == null) {
      throw Exception('No se pudo crear la conversacion.');
    }

    final conversationRef = FirebaseFirestore.instance
        .collection('conversations')
        .doc(resolvedConversationId);
    await conversationRef.set({
      'patientId': uid,
      'doctorId': doctor.id,
      'participantIds': [uid, doctor.id],
      'appointmentId': '',
      'patientName': AppState.userName,
      'patientEmail': AppState.userEmail,
      'doctorName': doctor.name,
      'doctorSpecialty': doctor.specialty,
      'doctorLocation': doctor.location,
      'doctorPhotoUrl': doctor.photoUrl,
      'status': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await conversationRef.collection('messages').add({
      'senderId': uid,
      'receiverId': doctor.id,
      'text': text,
      'type': 'text',
      'sentAt': FieldValue.serverTimestamp(),
      'readAt': null,
    });

    await conversationRef.update({
      'lastMessage': text,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'status': 'active',
    });
  }

  static Future<void> sendMessageToConversation({
    required String conversationId,
    required String text,
  }) async {
    final uid = _currentUid;
    if (!isReady || uid.isEmpty) {
      throw Exception('No hay una sesion activa para enviar mensajes.');
    }

    final conversationRef = FirebaseFirestore.instance
        .collection('conversations')
        .doc(conversationId);
    final snapshot = await conversationRef.get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) {
      throw Exception('La conversacion no existe.');
    }

    final participants = (data['participantIds'] as List<dynamic>? ?? [])
        .map((value) => value.toString())
        .toList(growable: false);
    if (!participants.contains(uid)) {
      throw Exception('No tienes acceso a esta conversacion.');
    }

    final receiverId = participants.firstWhere(
      (participantId) => participantId != uid,
      orElse: () => (data['patientId'] ?? data['doctorId'] ?? '').toString(),
    );

    await conversationRef.collection('messages').add({
      'senderId': uid,
      'receiverId': receiverId,
      'text': text,
      'type': 'text',
      'sentAt': FieldValue.serverTimestamp(),
      'readAt': null,
    });

    await conversationRef.update({
      'lastMessage': text,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'status': 'active',
    });
  }

  static Future<void> signOut() async {
    if (isReady) {
      await firebase_auth.FirebaseAuth.instance.signOut();
    }
  }

  static String get _currentUid {
    return firebase_auth.FirebaseAuth.instance.currentUser?.uid ??
        AppState.currentUserId;
  }

  static String _nameFromEmail(String email) {
    final rawName = email.split('@').first.replaceAll('.', ' ').trim();
    if (rawName.isEmpty) return 'Paciente SaludYA';
    return rawName
        .split(RegExp(r'\s+'))
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }

}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.gradientBlue, AppColors.gradientViolet],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const Spacer(),
                const TeleMediLogo(size: 112, color: Colors.white),
                const SizedBox(height: 36),
                const Text(
                  'SaludYA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 52,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Tu salud, nuestra prioridad',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                PrimaryButton(
                  label: 'Iniciar sesion',
                  background: Colors.white,
                  foreground: AppColors.primary,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                ),
                const SizedBox(height: 14),
                OutlineActionButton(
                  label: 'Registrate',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                ),
                const SizedBox(height: 34),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Iniciar sesion',
      subtitle: 'Ingresa con tu correo y contrasena para continuar.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              label: 'Email',
              hint: 'tu@correo.com',
              icon: Icons.mail_outline,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: _emailValidator,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Contrasena',
              hint: 'Minimo 6 caracteres',
              icon: Icons.lock_outline,
              controller: _passwordController,
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
              validator: _passwordValidator,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _showMessage(
                  context,
                  'Te enviaremos instrucciones a tu correo.',
                ),
                child: const Text('Olvidaste tu contrasena?'),
              ),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: _isLoading ? 'Ingresando...' : 'Iniciar sesion',
              onPressed: () async {
                if (_formKey.currentState!.validate()) {
                  setState(() => _isLoading = true);
                  try {
                    final result = await FirebaseBackend.signIn(
                      email: _emailController.text.trim(),
                      password: _passwordController.text.trim(),
                    );
                    AppState.setUser(result);
                    if (!context.mounted) return;
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const HomeShell()),
                      (_) => false,
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    _handleLoginError(error);
                  } finally {
                    if (mounted) setState(() => _isLoading = false);
                  }
                }
              },
            ),
            const SizedBox(height: 18),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                ),
                child: const Text('No tienes cuenta? Registrate'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _emailValidator(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Ingresa tu correo.';
    if (!text.contains('@') || !text.contains('.')) return 'Correo invalido.';
    return null;
  }

  String? _passwordValidator(String? value) {
    if ((value ?? '').length < 6) return 'Usa minimo 6 caracteres.';
    return null;
  }

  void _handleLoginError(Object error) {
    var title = 'No se pudo iniciar sesion';
    var message = 'Revisa tu correo y contrasena e intenta de nuevo.';

    if (error is firebase_auth.FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          title = 'Usuario no registrado';
          message = 'No existe una cuenta con ese correo.';
          break;
        case 'wrong-password':
        case 'invalid-credential':
          title = 'Contrasena incorrecta';
          message = 'La contrasena no coincide con este correo.';
          break;
        case 'invalid-email':
          title = 'Correo invalido';
          message = 'Escribe un correo valido.';
          break;
        case 'too-many-requests':
          title = 'Demasiados intentos';
          message = 'Espera unos minutos antes de volver a intentar.';
          break;
      }
    }

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Intentar de nuevo'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              );
            },
            child: const Text('Registrarme'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Crea tu cuenta',
      subtitle: 'Agenda consultas medicas desde cualquier lugar.',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            AppTextField(
              label: 'Nombre completo',
              hint: 'Tu nombre',
              icon: Icons.person_outline,
              controller: _nameController,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Ingresa tu nombre.' : null,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Email',
              hint: 'tu@correo.com',
              icon: Icons.mail_outline,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Ingresa tu correo.';
                if (!text.contains('@')) return 'Correo invalido.';
                return null;
              },
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Contrasena',
              hint: 'Minimo 6 caracteres',
              icon: Icons.lock_outline,
              controller: _passwordController,
              obscureText: true,
              validator: (value) =>
                  (value ?? '').length < 6 ? 'Usa minimo 6 caracteres.' : null,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Talla',
              hint: 'Ej. 1.70 m',
              icon: Icons.height,
              controller: _heightController,
              keyboardType: TextInputType.number,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Ingresa tu talla.' : null,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Peso',
              hint: 'Ej. 68 kg',
              icon: Icons.monitor_weight_outlined,
              controller: _weightController,
              keyboardType: TextInputType.number,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Ingresa tu peso.' : null,
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: _isLoading ? 'Creando cuenta...' : 'Crear cuenta',
              onPressed: () async {
                if (_formKey.currentState!.validate()) {
                  setState(() => _isLoading = true);
                  try {
                    final result = await FirebaseBackend.register(
                      name: _nameController.text.trim(),
                      email: _emailController.text.trim(),
                      password: _passwordController.text.trim(),
                      height: _heightController.text.trim(),
                      weight: _weightController.text.trim(),
                    );
                    AppState.setUser(result);
                    if (!context.mounted) return;
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const HomeShell()),
                      (_) => false,
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    _showMessage(context, 'No se pudo registrar: $error');
                  } finally {
                    if (mounted) setState(() => _isLoading = false);
                  }
                }
              },
            ),
            const SizedBox(height: 18),
            TextButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
              child: const Text('Ya tienes cuenta? Inicia sesion'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  Future<void> _bookDoctor(Doctor doctor) async {
    final appointmentCreated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BookingScreen(doctor: doctor)),
    );
    if (appointmentCreated == true && mounted) {
      setState(() => _selectedIndex = 1);
      _showMessage(context, 'Cita agendada correctamente.');
    }
  }

  Future<void> _openDoctors() async {
    final appointmentCreated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (pageContext) => Scaffold(
          appBar: AppBar(
            title: const Text('Especialistas'),
            backgroundColor: Colors.white,
          ),
          body: DoctorsScreen(
            onAppointmentCreated: () => Navigator.of(pageContext).pop(true),
          ),
        ),
      ),
    );
    if (appointmentCreated == true && mounted) {
      setState(() => _selectedIndex = 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (AppState.isDoctor) {
      return const DoctorHomeShell();
    }

    final pages = [
      DashboardScreen(
        onBook: _openDoctors,
        onBookDoctor: _bookDoctor,
        onAppointments: () => setState(() => _selectedIndex = 1),
      ),
      AppointmentsScreen(onBrowseDoctors: _openDoctors),
      const MessagesScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Citas',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class DoctorHomeShell extends StatefulWidget {
  const DoctorHomeShell({super.key});

  @override
  State<DoctorHomeShell> createState() => _DoctorHomeShellState();
}

class _DoctorHomeShellState extends State<DoctorHomeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DoctorDashboardScreen(),
      const DoctorAgendaScreen(),
      const DoctorPatientsScreen(),
      const DoctorMessagesScreen(),
      const DoctorProfileScreen(),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Pacientes',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.badge_outlined),
            selectedIcon: Icon(Icons.badge),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class DoctorDashboardScreen extends StatelessWidget {
  const DoctorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<Appointment>>(
        stream: FirebaseBackend.doctorAppointmentsStream(),
        builder: (context, snapshot) {
          final appointments = snapshot.data ?? const <Appointment>[];
          final todayKey = _localDateKey(DateTime.now());
          final todayAppointments = appointments
              .where((appointment) => appointment.dateKey == todayKey)
              .toList(growable: false);
          final pending = todayAppointments
              .where((appointment) => appointment.status == 'Pendiente')
              .length;
          final next = todayAppointments.isEmpty ? null : todayAppointments.first;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 64),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F438F), AppColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'SaludYA · Profesional',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => _showMessage(
                            context,
                            'No hay alertas nuevas.',
                          ),
                          icon: const Icon(
                            Icons.notifications_none,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const DoctorCurrentAvatar(radius: 27),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Panel profesional',
                                style: TextStyle(
                                  color: Color(0xDFFFFFFF),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                AppState.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const Text(
                                'Consultorio privado',
                                style: TextStyle(
                                  color: Color(0xDFFFFFFF),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -42),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      Expanded(
                        child: DoctorMetricCard(
                          icon: Icons.calendar_today_outlined,
                          value: todayAppointments.length.toString(),
                          label: 'Citas hoy',
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: DoctorMetricCard(
                          icon: Icons.pending_outlined,
                          value: pending.toString(),
                          label: 'Por confirmar',
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: DoctorMetricCard(
                          icon: Icons.chat_bubble_outline,
                          value: 'Chats',
                          label: 'Pacientes',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Próxima consulta',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatLocalLongDate(DateTime.now()),
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        appointments.isEmpty)
                      const Center(child: CircularProgressIndicator())
                    else if (next == null)
                      const EmptyStateCard(
                        icon: Icons.event_available_outlined,
                        title: 'No tienes citas para hoy',
                        text: 'Tu agenda permanece disponible para nuevas reservas.',
                      )
                    else
                      DoctorAppointmentCard(appointment: next, showAction: false),
                    const SizedBox(height: 24),
                    const SectionHeader(title: 'Después'),
                    const SizedBox(height: 10),
                    if (todayAppointments.length <= 1)
                      const Text(
                        'Sin más consultas programadas para hoy.',
                        style: TextStyle(color: AppColors.muted),
                      )
                    else
                      for (final appointment in todayAppointments.skip(1).take(3))
                        DoctorScheduleRow(appointment: appointment),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class DoctorMetricCard extends StatelessWidget {
  const DoctorMetricCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ],
      ),
    );
  }
}

class DoctorActionTile extends StatelessWidget {
  const DoctorActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.softBlue,
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text(subtitle),
      ),
    );
  }
}

class DoctorAgendaScreen extends StatefulWidget {
  const DoctorAgendaScreen({super.key});

  @override
  State<DoctorAgendaScreen> createState() => _DoctorAgendaScreenState();
}

class _DoctorAgendaScreenState extends State<DoctorAgendaScreen> {
  DateTime _selectedDate = DateTime.now();
  String? _updatingAppointmentId;

  List<DateTime> get _weekDays => List.generate(
    5,
    (index) => DateTime.now().add(Duration(days: index - 2)),
  );

  Future<void> _confirm(Appointment appointment) async {
    setState(() => _updatingAppointmentId = appointment.id);
    try {
      await FirebaseBackend.updateAppointmentStatus(
        appointmentId: appointment.id,
        status: 'Confirmada',
      );
    } catch (error) {
      if (mounted) _showMessage(context, 'No se pudo confirmar la cita: $error');
    } finally {
      if (mounted) setState(() => _updatingAppointmentId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedKey = _localDateKey(_selectedDate);
    return SafeArea(
      child: StreamBuilder<List<Appointment>>(
        stream: FirebaseBackend.doctorAppointmentsStream(),
        builder: (context, snapshot) {
          final appointments = (snapshot.data ?? const <Appointment>[])
              .where((appointment) => appointment.dateKey == selectedKey)
              .toList(growable: false);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              const Text(
                'Agenda',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatLocalLongDate(_selectedDate),
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              Row(
                children: _weekDays.map((date) {
                  final selected = _localDateKey(date) == selectedKey;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: date == _weekDays.last ? 0 : 7,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () => setState(() => _selectedDate = date),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _shortDayName(date.weekday),
                                style: TextStyle(
                                  color: selected ? Colors.white : AppColors.muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                date.day.toString(),
                                style: TextStyle(
                                  color: selected ? Colors.white : AppColors.navy,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.schedule_outlined, color: AppColors.primary, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Disponible de 09:00 a 16:00',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  appointments.isEmpty)
                const Center(child: CircularProgressIndicator())
              else if (appointments.isEmpty)
                const EmptyStateCard(
                  icon: Icons.event_busy_outlined,
                  title: 'No hay citas para este día',
                  text: 'La fecha se calcula con el calendario local del dispositivo.',
                )
              else
                for (final appointment in appointments) ...[
                  DoctorAppointmentCard(
                    appointment: appointment,
                    isUpdating: _updatingAppointmentId == appointment.id,
                    onConfirm: appointment.status == 'Pendiente'
                        ? () => _confirm(appointment)
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }

  String _shortDayName(int weekday) {
    const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return days[weekday - 1];
  }
}

class DoctorPatientsScreen extends StatefulWidget {
  const DoctorPatientsScreen({super.key});

  @override
  State<DoctorPatientsScreen> createState() => _DoctorPatientsScreenState();
}

class _DoctorPatientsScreenState extends State<DoctorPatientsScreen> {
  final _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<Appointment>>(
        stream: FirebaseBackend.doctorAppointmentsStream(),
        builder: (context, snapshot) {
          final uniquePatients = <String, Appointment>{};
          for (final appointment in snapshot.data ?? const <Appointment>[]) {
            uniquePatients[appointment.patientId] = appointment;
          }
          final query = _searchController.text.trim().toLowerCase();
          final patients = uniquePatients.values.where((appointment) {
            return appointment.patientName.toLowerCase().contains(query);
          }).toList(growable: false);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              const Text(
                'Pacientes',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Personas con una cita asociada a tu agenda.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Buscar por nombre',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 16),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  patients.isEmpty)
                const Center(child: CircularProgressIndicator())
              else if (patients.isEmpty)
                const EmptyStateCard(
                  icon: Icons.people_outline,
                  title: 'Sin pacientes que mostrar',
                  text: 'Cuando alguien reserve contigo, aparecerá vinculado a tu agenda.',
                )
              else
                for (final appointment in patients) ...[
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: cardDecoration(radius: 18),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.softBlue,
                          child: Text(
                            MessagesScreen._initialsFromName(appointment.patientName),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appointment.patientName,
                                style: const TextStyle(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Próxima cita: ${appointment.date} · ${appointment.time}',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AppointmentStatusChip(status: appointment.status),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class DoctorAppointmentCard extends StatelessWidget {
  const DoctorAppointmentCard({
    super.key,
    required this.appointment,
    this.showAction = true,
    this.isUpdating = false,
    this.onConfirm,
  });

  final Appointment appointment;
  final bool showAction;
  final bool isUpdating;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final canConfirm = appointment.status == 'Pendiente' && onConfirm != null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  appointment.mode,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                appointment.time,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.softBlue,
                child: Text(
                  MessagesScreen._initialsFromName(appointment.patientName),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.patientName,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      appointment.reason,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              AppointmentStatusChip(status: appointment.status),
            ],
          ),
          if (showAction && canConfirm) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: isUpdating ? null : onConfirm,
                child: Text(isUpdating ? 'Confirmando...' : 'Confirmar cita'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class DoctorCurrentAvatar extends StatelessWidget {
  const DoctorCurrentAvatar({super.key, required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Doctor?>(
      stream: FirebaseBackend.currentDoctorStream(),
      builder: (context, snapshot) {
        final doctor = snapshot.data;
        if (doctor != null) return DoctorAvatar(doctor: doctor, radius: radius);
        return CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.softBlue,
          child: Text(
            MessagesScreen._initialsFromName(AppState.userName),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w900,
            ),
          ),
        );
      },
    );
  }
}

class DoctorScheduleRow extends StatelessWidget {
  const DoctorScheduleRow({super.key, required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(
              appointment.time,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          Container(
            width: 3,
            height: 38,
            decoration: BoxDecoration(
              color: appointment.status == 'Pendiente'
                  ? const Color(0xFFA76509)
                  : AppColors.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              appointment.patientName,
              style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AppointmentStatusChip extends StatelessWidget {
  const AppointmentStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final confirmed = status == 'Confirmada';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: confirmed ? const Color(0xFFE9F8EF) : const Color(0xFFFFF5E5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        confirmed ? 'Confirmada' : 'Por confirmar',
        style: TextStyle(
          color: confirmed ? const Color(0xFF197146) : const Color(0xFFA76509),
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class DoctorMessagesScreen extends StatelessWidget {
  const DoctorMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const GradientTopBar(title: 'Chats de pacientes', showBack: false),
          Expanded(
            child: StreamBuilder<List<ChatConversation>>(
              stream: FirebaseBackend.conversationsStream(),
              builder: (context, snapshot) {
                final conversations =
                    (snapshot.data ?? const <ChatConversation>[])
                        .where(
                          (conversation) =>
                              conversation.doctorId == AppState.currentUserId,
                        )
                        .toList(growable: false);

                if (snapshot.connectionState == ConnectionState.waiting &&
                    conversations.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (conversations.isEmpty) {
                  return const EmptyStateCard(
                    icon: Icons.chat_bubble_outline,
                    title: 'Sin mensajes de pacientes',
                    text:
                        'Cuando un paciente te escriba, su conversacion aparecera aqui.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                  itemCount: conversations.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final conversation = conversations[index];
                    return DoctorConversationTile(conversation: conversation);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class DoctorConversationTile extends StatelessWidget {
  const DoctorConversationTile({super.key, required this.conversation});

  final ChatConversation conversation;

  @override
  Widget build(BuildContext context) {
    final patientName = conversation.patientName.isEmpty
        ? 'Paciente'
        : conversation.patientName;
    return ListTile(
      tileColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      leading: CircleAvatar(
        backgroundColor: AppColors.primary,
        child: Text(
          MessagesScreen._initialsFromName(patientName),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      title: Text(
        patientName,
        style: const TextStyle(
          color: AppColors.navy,
          fontSize: 17,
          fontWeight: FontWeight.w900,
        ),
      ),
      subtitle: Text(
        conversation.lastMessage.isEmpty
            ? 'Conversacion iniciada.'
            : conversation.lastMessage,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        conversation.time,
        style: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ConversationChatScreen(
            conversation: conversation,
            title: patientName,
            subtitle: conversation.patientEmail.isEmpty
                ? 'Paciente'
                : conversation.patientEmail,
          ),
        ),
      ),
    );
  }
}

class DoctorProfileScreen extends StatelessWidget {
  const DoctorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
        children: [
          const Text(
            'Perfil doctor',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 16),
          const Center(child: DoctorCurrentAvatar(radius: 42)),
          const SizedBox(height: 14),
          Center(
            child: Text(
              AppState.userName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Center(
            child: Text(
              AppState.userEmail,
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 22),
          const DoctorActionTile(
            icon: Icons.verified_outlined,
            title: 'Cuenta doctor',
            subtitle: 'Rol activo para atender pacientes privados.',
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Cerrar sesion',
            onPressed: () async {
              await FirebaseBackend.signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onBook,
    required this.onBookDoctor,
    required this.onAppointments,
  });

  final VoidCallback onBook;
  final Future<void> Function(Doctor doctor) onBookDoctor;
  final VoidCallback onAppointments;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<Doctor>>(
        stream: FirebaseBackend.doctorsStream(),
        builder: (context, snapshot) {
          final doctors = snapshot.data ?? AppState.doctors.value;
          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            children: [
              Row(
                children: [
                  const Text(
                    'SaludYA',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  IconButton.filledTonal(
                    onPressed: () =>
                        _showMessage(context, 'No hay alertas nuevas.'),
                    icon: const Icon(Icons.notifications_none),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Tu salud, con\nespecialistas cerca.',
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  height: 1.06,
                ),
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Médicos particulares verificados',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                readOnly: true,
                onTap: onBook,
                decoration: const InputDecoration(
                  hintText: 'Especialidad, médico o zona',
                  prefixIcon: Icon(Icons.search),
                  suffixIcon: Icon(Icons.tune),
                ),
              ),
              const SizedBox(height: 24),
              const SectionHeader(title: 'Explora por especialidad'),
              const SizedBox(height: 10),
              const SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    MarketplaceChip(label: 'Todos', selected: true),
                    SizedBox(width: 8),
                    MarketplaceChip(label: 'Cardiología'),
                    SizedBox(width: 8),
                    MarketplaceChip(label: 'Dermatología'),
                    SizedBox(width: 8),
                    MarketplaceChip(label: 'Medicina general'),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              SectionHeader(
                title: 'Médicos recomendados',
                actionLabel: 'Ver todos',
                onAction: onBook,
              ),
              const SizedBox(height: 12),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  doctors.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (doctors.isEmpty)
                EmptyStateCard(
                  icon: Icons.medical_services_outlined,
                  title: 'Aún no hay médicos disponibles',
                  text:
                      'Pronto encontrarás especialistas particulares en tu zona.',
                  buttonLabel: 'Explorar médicos',
                  onPressed: onBook,
                )
              else
                for (final doctor in doctors.take(3)) ...[
                  MarketplaceDoctorCard(
                    doctor: doctor,
                    onBook: () => onBookDoctor(doctor),
                  ),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 12),
              const SectionHeader(title: 'Tu salud en un solo lugar'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: QuickAccessCard(
                      icon: Icons.calendar_month_outlined,
                      label: 'Mis citas',
                      onTap: onAppointments,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: QuickAccessCard(
                      icon: Icons.chat_bubble_outline,
                      label: 'Mensajes',
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: QuickAccessCard(
                      icon: Icons.monitor_heart_outlined,
                      label: 'Métricas',
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class MarketplaceChip extends StatelessWidget {
  const MarketplaceChip({
    super.key,
    required this.label,
    this.selected = false,
  });

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : AppColors.navy,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class MarketplaceDoctorCard extends StatelessWidget {
  const MarketplaceDoctorCard({
    super.key,
    required this.doctor,
    required this.onBook,
  });

  final Doctor doctor;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(radius: 18),
      child: Column(
        children: [
          Row(
            children: [
              DoctorAvatar(doctor: doctor, radius: 27),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            doctor.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (doctor.isVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified,
                            color: AppColors.primary,
                            size: 17,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      doctor.specialty,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Text(
                '★ ${doctor.rating.toStringAsFixed(doctor.rating % 1 == 0 ? 0 : 1)}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.muted,
                size: 17,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  doctor.location,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
              const Icon(
                Icons.schedule_outlined,
                color: AppColors.muted,
                size: 17,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  doctor.nextSlot,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onBook,
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Reservar cita'),
            ),
          ),
        ],
      ),
    );
  }
}

class QuickAccessCard extends StatelessWidget {
  const QuickAccessCard({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.softBlue,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 23),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DoctorsScreen extends StatelessWidget {
  const DoctorsScreen({super.key, required this.onAppointmentCreated});

  final VoidCallback onAppointmentCreated;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<Doctor>>(
        stream: FirebaseBackend.doctorsStream(),
        builder: (context, snapshot) {
          final doctorList = snapshot.data ?? AppState.doctors.value;

          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Encuentra un especialista',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (AppState.isAdmin)
                    IconButton.filled(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => const AddDoctorSheet(),
                      ),
                      icon: const Icon(Icons.add),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                FirebaseBackend.isReady
                    ? 'Profesionales particulares disponibles para ti.'
                    : 'Explora especialistas particulares disponibles.',
                style: const TextStyle(color: AppColors.muted, height: 1.35),
              ),
              const SizedBox(height: 18),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Especialidad, médico o zona',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        _showMessage(context, 'Filtros proximamente.'),
                    icon: const Icon(Icons.tune),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  doctorList.isEmpty)
                const Center(child: CircularProgressIndicator())
              else if (doctorList.isEmpty)
                EmptyStateCard(
                  icon: Icons.medical_services_outlined,
                  title: 'Sin doctores',
                  text: AppState.isAdmin
                      ? 'Agrega tu primer doctor con el boton +.'
                      : 'Aun no hay doctores disponibles.',
                )
              else
                for (final doctor in doctorList) ...[
                  DoctorCard(
                    doctor: doctor,
                    onTap: () async {
                      final created = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookingScreen(doctor: doctor),
                        ),
                      );
                      if (created == true) onAppointmentCreated();
                    },
                    onDelete: AppState.isAdmin
                        ? () async {
                            await FirebaseBackend.deleteDoctor(doctor.id);
                            if (context.mounted) {
                              _showMessage(context, 'Doctor eliminado.');
                            }
                          }
                        : null,
                  ),
                  const SizedBox(height: 14),
                ],
            ],
          );
        },
      ),
    );
  }
}

class AddDoctorSheet extends StatefulWidget {
  const AddDoctorSheet({super.key});

  @override
  State<AddDoctorSheet> createState() => _AddDoctorSheetState();
}

class _AddDoctorSheetState extends State<AddDoctorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController(text: 'Saludya123!');
  final _specialtyController = TextEditingController(text: 'Medicina general');
  final _nextSlotController = TextEditingController(text: 'Disponible 9:00 AM');
  final _locationController = TextEditingController(text: 'Consulta privada');
  final _photoUrlController = TextEditingController();
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Publicar médico particular',
              style: TextStyle(
                color: AppColors.navy,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Nombre',
              hint: 'Dra. Maria Gonzalez',
              icon: Icons.person_outline,
              controller: _nameController,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Ingresa el nombre.' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Email de acceso',
              hint: 'doctor@saludya.com',
              icon: Icons.mail_outline,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Ingresa el correo.';
                if (!text.contains('@') || !text.contains('.')) {
                  return 'Correo invalido.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Contraseña temporal',
              hint: 'Minimo 6 caracteres',
              icon: Icons.lock_outline,
              controller: _passwordController,
              obscureText: true,
              validator: (value) =>
                  (value ?? '').length < 6 ? 'Usa minimo 6 caracteres.' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Especialidad',
              hint: 'Cardiologia',
              icon: Icons.medical_services_outlined,
              controller: _specialtyController,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Horario',
              hint: 'Disponible 11:15 AM',
              icon: Icons.schedule,
              controller: _nextSlotController,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Ubicación del consultorio',
              hint: 'Miraflores, Lima',
              icon: Icons.location_on_outlined,
              controller: _locationController,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Foto de perfil',
              hint: 'https://ejemplo.com/foto-doctor.jpg',
              icon: Icons.image_outlined,
              controller: _photoUrlController,
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: _isSaving ? 'Guardando...' : 'Guardar doctor',
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                setState(() => _isSaving = true);
                final email = _emailController.text.trim();
                final password = _passwordController.text.trim();
                final name = _nameController.text.trim();
                try {
                  await FirebaseBackend.createDoctorAccount(
                    name: name,
                    email: email,
                    password: password,
                    specialty: _specialtyController.text.trim(),
                    nextSlot: _nextSlotController.text.trim(),
                    location: _locationController.text.trim().isEmpty
                        ? 'Consulta privada'
                        : _locationController.text.trim(),
                    photoUrl: _photoUrlController.text.trim().isEmpty
                        ? null
                        : _photoUrlController.text.trim(),
                  );
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  _showDoctorCredentialsDialog(
                    context,
                    name: name,
                    email: email,
                    password: password,
                  );
                } catch (error) {
                  if (context.mounted) {
                    _showMessage(context, 'No se pudo guardar: $error');
                  }
                } finally {
                  if (mounted) setState(() => _isSaving = false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _specialtyController.dispose();
    _nextSlotController.dispose();
    _locationController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }
}

void _showDoctorCredentialsDialog(
  BuildContext context, {
  required String name,
  required String email,
  required String password,
}) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Accesos del doctor'),
      content: SelectableText(
        'Doctor: $name\nCorreo: $email\nContraseña temporal: $password',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Listo'),
        ),
      ],
    ),
  );
}

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.doctor});

  final Doctor doctor;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _reasonController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _selectedTime = '10:30 AM';
  String _selectedMode = 'Presencial';
  bool _isSaving = false;

  List<DateTime> get _availableDates => List.generate(
    5,
    (index) => DateTime.now().add(Duration(days: index)),
  );

  String get _selectedDateLabel =>
      '${_shortWeekday(_selectedDate.weekday)} ${_selectedDate.day}';

  String _shortWeekday(int weekday) {
    const labels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return labels[weekday - 1];
  }

  Future<void> _confirmAppointment() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Confirma tu cita',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Revisa los datos antes de reservar el horario.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.doctor.name,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.doctor.specialty,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 13),
                    Text(
                      '$_selectedDateLabel · $_selectedTime · $_selectedMode',
                      style: const TextStyle(
                        color: AppColors.gradientViolet,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Confirmar cita',
                onPressed: () => Navigator.pop(sheetContext, true),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetContext, false),
                  child: const Text('Volver a editar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isSaving = true);
    final reason = _reasonController.text.trim().isEmpty
        ? 'Consulta médica'
        : _reasonController.text.trim();
    try {
      final appointment = await FirebaseBackend.createAppointment(
        doctor: widget.doctor,
        localDate: _selectedDate,
        time: _selectedTime,
        timeMinutes: _timeToMinutes(_selectedTime),
        reason: reason,
        mode: _selectedMode,
      );
      AppState.appointments.insert(0, appointment);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        _showMessage(context, 'No se pudo reservar la cita: $error');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dates = _availableDates;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservar cita'),
        backgroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
        children: [
          const Text(
            'Paso 1 de 2',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Elige el mejor horario para ti',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 25,
              height: 1.15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Selecciona fecha, hora y el motivo de tu consulta.',
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: cardDecoration(radius: 18),
            child: Row(
              children: [
                DoctorAvatar(doctor: widget.doctor, radius: 25),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.doctor.name,
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${widget.doctor.specialty} · ${widget.doctor.location}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.doctor.isVerified)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F8EF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'Verificado',
                      style: TextStyle(
                        color: Color(0xFF197146),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Fecha disponible'),
          const SizedBox(height: 10),
          Row(
            children: dates.map((date) {
              final selected = date.year == _selectedDate.year &&
                  date.month == _selectedDate.month &&
                  date.day == _selectedDate.day;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: date == dates.last ? 0 : 7,
                  ),
                  child: _BookingDateButton(
                    weekday: _shortWeekday(date.weekday),
                    day: date.day.toString(),
                    selected: selected,
                    onTap: () => setState(() => _selectedDate = date),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Horarios para $_selectedDateLabel'),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 2.2,
            children: const [
              '9:00 AM', '10:30 AM', '12:00 PM', '2:00 PM', '3:30 PM', '5:00 PM',
            ].map((time) {
              return _BookingTimeButton(
                time: time,
                selected: _selectedTime == time,
                onTap: () => setState(() => _selectedTime = time),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Modalidad'),
          const SizedBox(height: 10),
          OptionSelector(
            options: const ['Presencial', 'Videollamada', 'Chat'],
            selected: _selectedMode,
            onSelected: (value) => setState(() => _selectedMode = value),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Motivo de consulta (opcional)'),
          const SizedBox(height: 10),
          TextField(
            controller: _reasonController,
            minLines: 2,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Ej. Consulta general y seguimiento de síntomas',
              hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tu cita',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_selectedDateLabel · $_selectedTime · $_selectedMode',
                  style: const TextStyle(
                    color: AppColors.gradientViolet,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: _isSaving ? 'Guardando cita...' : 'Continuar a confirmación',
            onPressed: _isSaving ? null : _confirmAppointment,
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'Podrás revisar el detalle antes de confirmar.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }
}

class _BookingDateButton extends StatelessWidget {
  const _BookingDateButton({
    required this.weekday,
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final String weekday;
  final String day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Text(
              weekday,
              style: TextStyle(
                color: selected ? Colors.white70 : AppColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              day,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.navy,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingTimeButton extends StatelessWidget {
  const _BookingTimeButton({
    required this.time,
    required this.selected,
    required this.onTap,
  });

  final String time;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlue : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Center(
          child: Text(
            time,
            style: TextStyle(
              color: selected ? AppColors.gradientViolet : AppColors.navy,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const GradientTopBar(title: 'Mis Mensajes', showBack: false),
          Expanded(
            child: FirebaseBackend.isReady && AppState.currentUserId.isNotEmpty
                ? StreamBuilder<List<ChatConversation>>(
                    stream: FirebaseBackend.conversationsStream(),
                    builder: (context, snapshot) {
                      final firestoreItems =
                          snapshot.data
                              ?.map(ConversationItem.fromChatConversation)
                              .toList(growable: false) ??
                          const <ConversationItem>[];
                      final items = firestoreItems.isEmpty
                          ? _conversationsFromAppointments()
                          : firestoreItems;
                      return _ConversationList(items: items);
                    },
                  )
                : _ConversationList(items: _conversationsFromAppointments()),
          ),
        ],
      ),
    );
  }

  List<ConversationItem> _conversationsFromAppointments() {
    final Map<String, ConversationItem> conversations = {};
    for (final appointment in AppState.appointments) {
      conversations.putIfAbsent(appointment.doctor.id, () {
        final messages = AppState.messagesForDoctor(appointment.doctor.id);
        final lastMessage = messages.isEmpty ? null : messages.last;
        return ConversationItem(
          doctor: appointment.doctor,
          initials: _initialsFromName(appointment.doctor.name),
          preview:
              lastMessage?.text ??
              'Consulta ${appointment.mode.toLowerCase()} agendada.',
          time: lastMessage?.time ?? appointment.time,
          conversationId: null,
        );
      });
    }
    return conversations.values.toList(growable: false);
  }

  static String _initialsFromName(String name) {
    final cleanName = name.replaceAll('Dra.', '').replaceAll('Dr.', '').trim();
    final parts = cleanName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'DR';
    final first = parts.first[0];
    final second = parts.length > 1 ? parts.last[0] : '';
    return '$first$second'.toUpperCase();
  }
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.patientEmail,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialty,
    required this.doctorLocation,
    required this.doctorPhotoUrl,
    required this.lastMessage,
    required this.updatedAt,
  });

  factory ChatConversation.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final updatedAt = _dateFromFirestoreValue(
      data['updatedAt'] ?? data['lastMessageAt'] ?? data['createdAt'],
    );

    return ChatConversation(
      id: doc.id,
      patientId: (data['patientId'] ?? '').toString(),
      patientName: (data['patientName'] ?? '').toString(),
      patientEmail: (data['patientEmail'] ?? '').toString(),
      doctorId: (data['doctorId'] ?? '').toString(),
      doctorName: (data['doctorName'] ?? 'Doctor sin nombre').toString(),
      doctorSpecialty: (data['doctorSpecialty'] ?? 'Medicina general')
          .toString(),
      doctorLocation: (data['doctorLocation'] ?? 'Consulta privada').toString(),
      doctorPhotoUrl: data['doctorPhotoUrl']?.toString(),
      lastMessage: (data['lastMessage'] ?? '').toString(),
      updatedAt: updatedAt,
    );
  }

  final String id;
  final String patientId;
  final String patientName;
  final String patientEmail;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialty;
  final String doctorLocation;
  final String? doctorPhotoUrl;
  final String lastMessage;
  final DateTime updatedAt;

  String get time => _formatClock(updatedAt);

  Doctor toDoctor() {
    return Doctor(
      id: doctorId,
      name: doctorName,
      specialty: doctorSpecialty,
      rating: 5,
      nextSlot: 'Disponible',
      color: AppColors.primary,
      icon: Icons.person,
      photoUrl: doctorPhotoUrl,
      location: doctorLocation,
    );
  }
}

class ConversationItem {
  const ConversationItem({
    required this.doctor,
    required this.initials,
    required this.preview,
    required this.time,
    required this.conversationId,
  });

  factory ConversationItem.fromChatConversation(ChatConversation conversation) {
    final doctor = conversation.toDoctor();
    return ConversationItem(
      doctor: doctor,
      initials: MessagesScreen._initialsFromName(doctor.name),
      preview: conversation.lastMessage.isEmpty
          ? 'Conversacion iniciada.'
          : conversation.lastMessage,
      time: conversation.time,
      conversationId: conversation.id,
    );
  }

  final Doctor doctor;
  final String initials;
  final String preview;
  final String time;
  final String? conversationId;
}

class _ConversationList extends StatelessWidget {
  const _ConversationList({required this.items});

  final List<ConversationItem> items;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        const Text(
          'Chat',
          style: TextStyle(color: Colors.white, fontSize: 0, height: 0),
        ),
        TextField(
          decoration: InputDecoration(
            hintText: 'Buscar conversaciones...',
            fillColor: AppColors.appGray,
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(7),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(7),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            FilterChip(
              selected: true,
              onSelected: (_) {},
              label: const Text('Todos'),
              selectedColor: AppColors.primary,
              checkmarkColor: Colors.white,
              labelStyle: const TextStyle(color: Colors.white),
            ),
            const SizedBox(width: 8),
            FilterChip(
              selected: false,
              onSelected: (_) {},
              label: const Text('No leidos'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const EmptyStateCard(
            icon: Icons.chat_bubble_outline,
            title: 'Sin chats activos',
            text: 'Agenda una consulta para habilitar el chat con tu doctor.',
          )
        else
          for (final item in items)
            ConversationTile(
              initials: item.initials,
              name: item.doctor.name,
              specialty: item.doctor.specialty,
              preview: item.preview,
              time: item.time,
              unread: '',
              doctor: item.doctor,
              conversationId: item.conversationId,
            ),
      ],
    );
  }
}

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key, required this.onBrowseDoctors});

  final VoidCallback onBrowseDoctors;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  final _searchController = TextEditingController();

  List<Appointment> _filteredAppointments(List<Appointment> allAppointments) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return allAppointments;
    return allAppointments.where((appointment) {
      final searchable = [
        appointment.doctor.name,
        appointment.doctor.specialty,
        appointment.doctor.location,
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<Appointment>>(
        stream: FirebaseBackend.patientAppointmentsStream(),
        builder: (context, snapshot) {
          final allAppointments = snapshot.data ?? List.of(AppState.appointments);
          final appointments = _filteredAppointments(allAppointments);
          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            children: [
          const Text(
            'Mis citas',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tus próximas consultas, siempre a la mano.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Buscar por médico o especialidad',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 22),
          if (snapshot.connectionState == ConnectionState.waiting &&
              allAppointments.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 44),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (allAppointments.isEmpty)
            EmptyStateCard(
              icon: Icons.event_busy_outlined,
              title: 'No tienes citas',
              text: 'Reserva una consulta y aparecerá aquí.',
              buttonLabel: 'Buscar especialistas',
              onPressed: widget.onBrowseDoctors,
            )
          else if (appointments.isEmpty)
            const EmptyStateCard(
              icon: Icons.search_off_outlined,
              title: 'No encontramos citas',
              text: 'Prueba con otro médico, especialidad o ubicación.',
            )
          else
            ...[
              const Text(
                'PENDIENTES',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 10),
            ],
            for (final appointment in appointments) ...[
              AppointmentCard(appointment: appointment),
              const SizedBox(height: 10),
            ],
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userName = AppState.userName.trim().isEmpty
        ? 'Paciente SaludYA'
        : AppState.userName.trim();
    final userEmail = AppState.userEmail.trim().isEmpty
        ? 'correo no disponible'
        : AppState.userEmail.trim();
    final userHeight = AppState.userHeight.trim().isEmpty
        ? '—'
        : AppState.userHeight.trim();
    final userWeight = AppState.userWeight.trim().isEmpty
        ? '—'
        : AppState.userWeight.trim();

    return ColoredBox(
      color: AppColors.appGray,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
          children: [
            const Text(
              'SALUDYA',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  color: AppColors.navy,
                  size: 23,
                ),
                const SizedBox(width: 24),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      userEmail,
                      style: const TextStyle(
                        color: AppColors.gradientViolet,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                Expanded(
                  child: ProfileStat(
                    value: AppState.appointments.length.toString(),
                    label: 'Consultas',
                  ),
                ),
                Expanded(child: ProfileStat(value: userHeight, label: 'Talla')),
                Expanded(child: ProfileStat(value: userWeight, label: 'Peso')),
              ],
            ),
            const SizedBox(height: 28),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 32),
            const Text(
              'INFORMACIÓN PERSONAL',
              style: TextStyle(
                color: AppColors.gradientViolet,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 14),
          const ProfileTile(
            icon: Icons.person_outline,
            label: 'Datos personales',
            iconColor: AppColors.primary,
            iconBackground: AppColors.softBlue,
          ),
          const ProfileTile(
            icon: Icons.assignment_outlined,
            label: 'Historial Medico',
            iconColor: Color(0xFF10B981),
            iconBackground: AppColors.mint,
            useAssetIcon: true,
          ),
          ProfileTile(
            icon: Icons.favorite_border,
            label: 'Mis métricas',
            iconColor: Colors.red,
            iconBackground: AppColors.redSoft,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HealthMetricsScreen()),
            ),
          ),
          const SizedBox(height: 30),
          const Padding(
            padding: EdgeInsets.zero,
            child: Text(
              'CONFIGURACIÓN',
              style: TextStyle(
                color: AppColors.gradientViolet,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ProfileTile(
            icon: Icons.accessibility_new,
            label: 'Accesibilidad',
            iconColor: AppColors.primary,
            iconBackground: AppColors.softBlue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AccessibilityScreen()),
            ),
          ),
          ProfileTile(
            icon: Icons.notifications_none,
            label: 'Notificaciones',
            iconColor: Color(0xFFB8B000),
            iconBackground: AppColors.yellowSoft,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationSettingsScreen(),
              ),
            ),
          ),
          ProfileTile(
            icon: Icons.logout,
            label: 'Cerrar sesion',
            iconColor: Colors.red,
            iconBackground: AppColors.redSoft,
            onTap: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
              (_) => false,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
      ),
    );
  }
}

class HealthMetricsScreen extends StatelessWidget {
  const HealthMetricsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userName = AppState.userName.trim().isEmpty
        ? 'Paciente'
        : AppState.userName.trim();
    final userHeight = AppState.userHeight.trim().isEmpty
        ? 'Sin dato'
        : AppState.userHeight.trim();
    final userWeight = AppState.userWeight.trim().isEmpty
        ? 'Sin dato'
        : AppState.userWeight.trim();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const GradientTopBar(title: 'Metricas de Salud'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.gradientBlue, AppColors.lilac],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.22),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Text(
                      'Hola, $userName!\nBienvenido a tu seguimiento de salud personal.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Metricas de salud',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Text(
                        _todayLabel(),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.2,
                    children: [
                      HealthMetricTile(
                        icon: Icons.monitor_weight_outlined,
                        label: 'Peso',
                        value: userWeight,
                      ),
                      HealthMetricTile(
                        icon: Icons.accessibility_new,
                        label: 'Altura',
                        value: userHeight,
                      ),
                      const HealthMetricTile(
                        icon: Icons.water_drop_outlined,
                        label: 'Agua',
                        value: 'Pendiente',
                      ),
                      const HealthMetricTile(
                        icon: Icons.monitor_heart_outlined,
                        label: 'Frecuencia cardiaca',
                        value: 'Pendiente',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const HealthSummaryCard(
                    icon: Icons.playlist_add_check_circle_outlined,
                    title: 'Estado general de salud',
                    text: 'Pendiente de evaluacion medica.',
                  ),
                  const SizedBox(height: 10),
                  const HealthSummaryCard(
                    icon: Icons.directions_walk,
                    title: 'Actividad diaria',
                    text: 'Sin registro de actividad.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _todayLabel() {
    const months = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    final now = DateTime.now();
    return 'Hoy, ${now.day} ${months[now.month - 1]}';
  }
}

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool general = true;
  bool calls = true;
  bool messages = true;
  bool appointments = true;
  bool vibration = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const GradientTopBar(title: 'Notificaciones'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                children: [
                  SettingsSwitchTile(
                    label: 'Notificacion general',
                    value: general,
                    onChanged: (value) => setState(() => general = value),
                  ),
                  SettingsSwitchTile(
                    label: 'Llamadas',
                    value: calls,
                    onChanged: (value) => setState(() => calls = value),
                  ),
                  SettingsSwitchTile(
                    label: 'Mensajes',
                    value: messages,
                    onChanged: (value) => setState(() => messages = value),
                  ),
                  SettingsSwitchTile(
                    label: 'Consultas',
                    value: appointments,
                    onChanged: (value) => setState(() => appointments = value),
                  ),
                  SettingsSwitchTile(
                    label: 'Vibracion',
                    value: vibration,
                    onChanged: (value) => setState(() => vibration = value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AccessibilityScreen extends StatefulWidget {
  const AccessibilityScreen({super.key});

  @override
  State<AccessibilityScreen> createState() => _AccessibilityScreenState();
}

class _AccessibilityScreenState extends State<AccessibilityScreen> {
  double textSize = 1;
  bool highContrast = false;

  @override
  void initState() {
    super.initState();
    textSize = AppState.accessibilityTextSize;
    highContrast = AppState.highContrast;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: highContrast ? Colors.black : Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const GradientTopBar(title: 'Accesibilidad'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                children: [
                  Text(
                    'Tamano de texto',
                    style: TextStyle(
                      color: highContrast ? Colors.white : AppColors.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tu texto se vera asi:',
                    style: TextStyle(
                      color: highContrast ? Colors.white : AppColors.navy,
                      fontSize: 12 + (textSize * 2),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '123456789!%&/()',
                    style: TextStyle(
                      color: highContrast ? Colors.white : AppColors.navy,
                      fontSize: 10 + (textSize * 2),
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        'A',
                        style: TextStyle(
                          color: highContrast ? Colors.white : AppColors.navy,
                          fontSize: 14,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: textSize,
                          min: 0,
                          max: 2,
                          divisions: 2,
                          onChanged: (value) =>
                              setState(() => textSize = value),
                        ),
                      ),
                      Text(
                        'A',
                        style: TextStyle(
                          color: highContrast ? Colors.white : AppColors.navy,
                          fontSize: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SettingsSwitchTile(
                    label: 'Alto contraste',
                    value: highContrast,
                    textColor: highContrast ? Colors.white : AppColors.navy,
                    onChanged: (value) => setState(() => highContrast = value),
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: 'Guardar cambios',
                    onPressed: () {
                      AppState.saveAccessibility(
                        textSize: textSize,
                        contrast: highContrast,
                      );
                      _showMessage(
                        context,
                        'Cambios de accesibilidad guardados.',
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HealthMetricTile extends StatelessWidget {
  const HealthMetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.gradientBlue, AppColors.lilac],
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HealthSummaryCard extends StatelessWidget {
  const HealthSummaryCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.gradientBlue, AppColors.lilac],
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  text,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.textColor = AppColors.navy,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: textColor, fontWeight: FontWeight.w900),
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class GradientTopBar extends StatelessWidget {
  const GradientTopBar({super.key, required this.title, this.showBack = true});

  final String title;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.gradientBlue, AppColors.gradientViolet],
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: showBack
                ? IconButton(
                    padding: EdgeInsets.zero,
                    color: Colors.white,
                    icon: const Icon(Icons.chevron_left, size: 30),
                    onPressed: () => Navigator.maybePop(context),
                  )
                : null,
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.initials,
    required this.name,
    required this.specialty,
    required this.preview,
    required this.time,
    required this.unread,
    required this.doctor,
    this.conversationId,
  });

  final String initials;
  final String name;
  final String specialty;
  final String preview;
  final String time;
  final String unread;
  final Doctor doctor;
  final String? conversationId;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      tileColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: CircleAvatar(
        radius: 19,
        backgroundColor: AppColors.primary,
        child: Text(
          initials,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      title: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.navy,
          fontSize: 17,
          fontWeight: FontWeight.w900,
        ),
      ),
      subtitle: Text(
        '$specialty\n$preview',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (time.isNotEmpty)
            Text(time, style: const TextStyle(color: AppColors.navy)),
          if (unread.isNotEmpty) ...[
            const SizedBox(height: 8),
            CircleAvatar(
              radius: 10,
              backgroundColor: AppColors.primary,
              child: Text(
                unread,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ],
        ],
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DoctorChatScreen(
            initials: initials,
            name: name,
            specialty: specialty,
            preview: preview,
            doctor: doctor,
            conversationId: conversationId,
          ),
        ),
      ),
    );
  }
}

class DoctorChatScreen extends StatefulWidget {
  const DoctorChatScreen({
    super.key,
    required this.initials,
    required this.name,
    required this.specialty,
    required this.preview,
    required this.doctor,
    this.conversationId,
  });

  final String initials;
  final String name;
  final String specialty;
  final String preview;
  final Doctor doctor;
  final String? conversationId;

  @override
  State<DoctorChatScreen> createState() => _DoctorChatScreenState();
}

class _DoctorChatScreenState extends State<DoctorChatScreen> {
  final _messageController = TextEditingController();
  late final Future<String?> _conversationIdFuture;
  String? _conversationId;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    _conversationIdFuture =
        widget.conversationId == null && FirebaseBackend.isReady
        ? FirebaseBackend.ensureConversationForDoctor(widget.doctor).then((id) {
            _conversationId = id;
            return id;
          })
        : Future.value(widget.conversationId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appGray,
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            DoctorAvatar(doctor: widget.doctor, radius: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    widget.specialty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: FirebaseBackend.isReady && AppState.currentUserId.isNotEmpty
                ? FutureBuilder<String?>(
                    future: _conversationIdFuture,
                    builder: (context, snapshot) {
                      final conversationId = snapshot.data;
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (conversationId == null || conversationId.isEmpty) {
                        return const EmptyChatState();
                      }
                      return StreamBuilder<List<ChatMessage>>(
                        stream: FirebaseBackend.messagesStream(conversationId),
                        builder: (context, snapshot) {
                          final messages =
                              snapshot.data ?? const <ChatMessage>[];
                          if (messages.isEmpty) {
                            return const EmptyChatState();
                          }
                          return _MessagesList(messages: messages);
                        },
                      );
                    },
                  )
                : _MessagesList(
                    messages: AppState.messagesForDoctor(widget.doctor.id),
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Escribe un mensaje...',
                        fillColor: AppColors.appGray,
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: _isSending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    setState(() => _isSending = true);

    try {
      if (FirebaseBackend.isReady && AppState.currentUserId.isNotEmpty) {
        final conversationId =
            _conversationId ??
            await FirebaseBackend.ensureConversationForDoctor(widget.doctor);
        _conversationId = conversationId;
        await FirebaseBackend.sendMessage(
          doctor: widget.doctor,
          text: text,
          conversationId: conversationId,
        );
      } else {
        final message = ChatMessage(
          text: text,
          isUser: true,
          time: TimeOfDay.now().format(context),
        );
        setState(() {
          AppState.addChatMessage(widget.doctor.id, message);
        });
      }
    } catch (error) {
      if (!mounted) return;
      _messageController.text = text;
      debugPrint('Error enviando mensaje: $error');
      _showMessage(context, 'No se pudo enviar el mensaje.');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}

class ConversationChatScreen extends StatefulWidget {
  const ConversationChatScreen({
    super.key,
    required this.conversation,
    required this.title,
    required this.subtitle,
  });

  final ChatConversation conversation;
  final String title;
  final String subtitle;

  @override
  State<ConversationChatScreen> createState() => _ConversationChatScreenState();
}

class _ConversationChatScreenState extends State<ConversationChatScreen> {
  final _messageController = TextEditingController();
  bool _isSending = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appGray,
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.primary,
              child: Text(
                MessagesScreen._initialsFromName(widget.title),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    widget.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: FirebaseBackend.messagesStream(widget.conversation.id),
              builder: (context, snapshot) {
                final messages = snapshot.data ?? const <ChatMessage>[];
                return _MessagesList(messages: messages);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Escribe un mensaje...',
                        fillColor: AppColors.appGray,
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: _isSending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    setState(() => _isSending = true);

    try {
      await FirebaseBackend.sendMessageToConversation(
        conversationId: widget.conversation.id,
        text: text,
      );
    } catch (error) {
      if (!mounted) return;
      _messageController.text = text;
      debugPrint('Error enviando mensaje: $error');
      _showMessage(context, 'No se pudo enviar el mensaje.');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}

class _MessagesList extends StatelessWidget {
  const _MessagesList({required this.messages});

  final List<ChatMessage> messages;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return const EmptyChatState();
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      itemCount: messages.length,
      itemBuilder: (context, index) => ChatBubble(message: messages[index]),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
  });

  factory ChatMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final senderId = (data['senderId'] ?? '').toString();
    final sentAt = _dateFromFirestoreValue(data['sentAt']);

    return ChatMessage(
      text: (data['text'] ?? '').toString(),
      isUser: senderId == AppState.currentUserId,
      time: _formatClock(sentAt),
    );
  }

  final String text;
  final bool isUser;
  final String time;
}

DateTime _dateFromFirestoreValue(Object? value) {
  if (value is Timestamp) {
    return value.toDate();
  }
  if (value is DateTime) {
    return value;
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

String _formatClock(DateTime value) {
  if (value.millisecondsSinceEpoch == 0) {
    return '';
  }
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}

class EmptyChatState extends StatelessWidget {
  const EmptyChatState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              child: const Icon(
                Icons.chat_bubble_outline,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Aun no hay mensajes',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.navy,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Escribe tu consulta y enviala cuando estes listo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final alignment = message.isUser
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;
    final bubbleColor = message.isUser ? AppColors.primary : Colors.white;
    final textColor = message.isUser ? Colors.white : AppColors.navy;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.76,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              message.text,
              style: TextStyle(color: textColor, height: 1.35),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message.time,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class ProfileStat extends StatelessWidget {
  const ProfileStat({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
      ],
    );
  }
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.white),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(25, 8, 25, 28),
          children: [
            const Center(
              child: TeleMediLogo(size: 74, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 15,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 34),
            child,
          ],
        ),
      ),
    );
  }
}

class TeleMediLogo extends StatelessWidget {
  const TeleMediLogo({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: TeleMediCrossPainter(color)),
    );
  }
}

class TeleMediCrossPainter extends CustomPainter {
  const TeleMediCrossPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final bar = size.width * 0.36;
    final radius = Radius.circular(size.width * 0.16);
    final center = Offset(size.width / 2, size.height / 2);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: bar, height: size.height),
        radius,
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: size.width, height: bar),
        radius,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant TeleMediCrossPainter oldDelegate) =>
      oldDelegate.color != color;
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.background = AppColors.primary,
    this.foreground = Colors.white,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class OutlineActionButton extends StatelessWidget {
  const OutlineActionButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.76)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.validator,
    this.suffixIcon,
    this.maxLines = 1,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? Function(String?)? validator;
  final Widget? suffixIcon;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon),
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 14),
          Text(label, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class DoctorAvatar extends StatelessWidget {
  const DoctorAvatar({super.key, required this.doctor, required this.radius});

  final Doctor doctor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final photoUrl = doctor.photoUrl?.trim();
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;

    return CircleAvatar(
      radius: radius,
      backgroundColor: hasPhoto
          ? Colors.white
          : doctor.color.withValues(alpha: 0.12),
      foregroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
      child: hasPhoto
          ? null
          : Icon(doctor.icon, color: doctor.color, size: radius),
    );
  }
}

class DoctorCard extends StatelessWidget {
  const DoctorCard({
    super.key,
    required this.doctor,
    this.onTap,
    this.onDelete,
    this.compact = false,
  });

  final Doctor doctor;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!compact) {
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              DoctorAvatar(doctor: doctor, radius: 29),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doctor.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            doctor.specialty,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        InfoBadge(
                          icon: Icons.star,
                          label: doctor.rating.toStringAsFixed(
                            doctor.rating.truncateToDouble() == doctor.rating
                                ? 0
                                : 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const InfoBadge(icon: Icons.alarm, label: '46'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Eliminar doctor',
                  icon: const Icon(Icons.delete_outline, color: Colors.white),
                  onPressed: onDelete,
                )
              else
                const CircleAvatar(
                  radius: 10,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.favorite, color: Colors.black, size: 14),
                ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),
        child: Row(
          children: [
            DoctorAvatar(doctor: doctor, radius: 29),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.name,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    doctor.specialty,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          color: Color(0xFFF59E0B),
                          size: 17,
                        ),
                        const SizedBox(width: 4),
                        Text('${doctor.rating}'),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            doctor.nextSlot,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.mint),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class AppointmentCard extends StatelessWidget {
  const AppointmentCard({super.key, required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: appointment.doctor.color.withValues(
                  alpha: 0.12,
                ),
                child: Icon(
                  appointment.doctor.icon,
                  color: appointment.doctor.color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.doctor.name,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      appointment.doctor.specialty,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              InfoPill(
                icon: Icons.calendar_today_outlined,
                label: appointment.date,
              ),
              InfoPill(icon: Icons.schedule, label: appointment.time),
              InfoPill(
                icon: Icons.video_call_outlined,
                label: appointment.mode,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            appointment.reason,
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class OptionSelector extends StatelessWidget {
  const OptionSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        final isSelected = option == selected;
        return ChoiceChip(
          selected: isSelected,
          label: Text(option),
          onSelected: (_) => onSelected(option),
          selectedColor: AppColors.softBlue,
          labelStyle: TextStyle(
            color: isSelected ? AppColors.primary : AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
          side: BorderSide(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        );
      }).toList(),
    );
  }
}

class SpecialtyChip extends StatelessWidget {
  const SpecialtyChip({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18, color: AppColors.primary),
      label: Text(label),
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.border),
      labelStyle: const TextStyle(
        color: AppColors.navy,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class InfoBadge extends StatelessWidget {
  const InfoBadge({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.black, size: 13),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class InfoPill extends StatelessWidget {
  const InfoPill({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primary, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.buttonLabel,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String text;
  final String? buttonLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.softBlue,
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          if (buttonLabel != null && onPressed != null) ...[
            const SizedBox(height: 14),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel!)),
          ],
        ],
      ),
    );
  }
}

class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: cardDecoration(),
      child: ListTile(
        tileColor: Colors.white,
        leading: CircleAvatar(
          backgroundColor: AppColors.softBlue,
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class ProfileTile extends StatelessWidget {
  const ProfileTile({
    super.key,
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.iconBackground,
    this.useAssetIcon = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final Color iconBackground;
  final bool useAssetIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: cardDecoration(radius: 17),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        minVerticalPadding: 12,
        leading: SizedBox(
          width: 24,
          child: Center(
            child: useAssetIcon
                ? ImageIcon(
                    const AssetImage('assets/icons/file_dock_add.png'),
                    color: iconColor,
                    size: 21,
                  )
                : Icon(icon, color: iconColor, size: 22),
          ),
        ),
        title: Text(
          label,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: AppColors.navy,
          size: 22,
        ),
        onTap: onTap ?? () => _showMessage(context, '$label próximamente.'),
      ),
    );
  }
}

BoxDecoration cardDecoration({double radius = 22}) {
  final highContrast = AppState.highContrast;
  return BoxDecoration(
    color: highContrast ? const Color(0xFF111111) : Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: highContrast ? Colors.white : AppColors.border),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF15213D).withValues(alpha: 0.06),
        blurRadius: 20,
        offset: const Offset(0, 10),
      ),
    ],
  );
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
