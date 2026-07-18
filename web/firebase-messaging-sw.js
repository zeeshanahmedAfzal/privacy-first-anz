// Firebase Messaging Background Service Worker
importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js');

// Initialize Firebase with the workspace credentials
firebase.initializeApp({
  apiKey: "AIzaSyCfZTytwLhBaloCV7ZNK7xcb6eU_Zrmkzo",
  authDomain: "privacy--first.firebaseapp.com",
  projectId: "privacy--first",
  storageBucket: "privacy--first.firebasestorage.app",
  messagingSenderId: "501876744345",
  appId: "1:501876744345:web:295684f308102cf7a25808",
});

const messaging = firebase.messaging();

// Handle background messaging intercept
messaging.onBackgroundMessage((payload) => {
  console.log('[firebase-messaging-sw.js] Received background message ', payload);
  
  const notificationTitle = payload.notification?.title || "Privacy First Alert";
  const notificationOptions = {
    body: payload.notification?.body || "A new alert is available.",
    icon: '/favicon.png',
  };

  return self.registration.showNotification(notificationTitle, notificationOptions);
});
