import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/app_state.dart';
import 'data/repositories.dart';
import 'services/notification_service.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Cache Firestore persistant (hors ligne / synchro auto).
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await NotificationService.init();

  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;
  final storage = FirebaseStorage.instance;
  final authRepo = AuthRepository(auth, db);

  final state = AppState(
    auth: authRepo,
    users: UserRepository(db, authRepo),
    referentiel: ReferentielRepository(db),
    seances: SeanceRepository(db),
    absences: AbsenceRepository(db),
    reclamations: ReclamationRepository(db, storage),
    faces: FaceRepository(db),
  );
  await state.bootstrap();

  runApp(ChangeNotifierProvider.value(value: state, child: const AbsencesAppRoot()));
}
