// Firebase proje ayarları. Firebase konsolundan alınan değerler buraya yazılır.
// Bu değerler gizli şifre değildir; uygulamayı Firebase projesine bağlayan
// kimlik bilgileridir. Veriyi koruyan şey firestore.rules dosyasındaki kurallardır.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

const _web = FirebaseOptions(
  apiKey: 'AIzaSyAIDV6SpWj7NHIHH14Jszgmi6gdtVR8UGs',
  appId: '1:135089811012:web:a0341802d310466478d611',
  messagingSenderId: '135089811012',
  projectId: 'denge-app-2f236',
  authDomain: 'denge-app-2f236.firebaseapp.com',
  storageBucket: 'denge-app-2f236.firebasestorage.app',
);

const _android = FirebaseOptions(
  apiKey: 'AIzaSyBgvx6Zf2226mbfjJdA5FhXPxetWu2cmq0',
  appId: '1:135089811012:android:162dba3d24463e4278d611',
  messagingSenderId: '135089811012',
  projectId: 'denge-app-2f236',
  storageBucket: 'denge-app-2f236.firebasestorage.app',
);

FirebaseOptions get firebaseOptions => kIsWeb ? _web : _android;
// --dart-define=DEMO=true ile derlenirse Firebase yerine örnek veriler kullanılır.
bool get firebaseConfigured =>
    !const bool.fromEnvironment('DEMO') && firebaseOptions.apiKey.isNotEmpty;
