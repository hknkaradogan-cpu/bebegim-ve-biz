import 'package:firebase_core/firebase_core.dart';

import 'servis/io.dart';

/// Firebase istemci kimlikleri gizli değildir; erişimi `firebase/firestore.rules` korur.
FirebaseOptions get firebaseAyar => FirebaseOptions(
      apiKey: 'AIzaSyBT2lXwkvgREn0mQsuyhM-Lo9W7GfX9zSo',
      appId: Platform.isIOS ? '1:579679475829:ios:1921d7b8e1e153714c803c' : '1:579679475829:android:ff42250695096cae4c803c',
      authDomain: 'bebegim-ve-biz.firebaseapp.com',
      messagingSenderId: '579679475829',
      projectId: 'bebegim-ve-biz',
      storageBucket: 'bebegim-ve-biz.firebasestorage.app',
      iosBundleId: 'com.bebegimvebiz.app',
    );
