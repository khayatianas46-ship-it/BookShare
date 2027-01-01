// Optionnel (forfait Firebase Blaze) : envoie une notification push à chaque
// notification créée dans Firestore.
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

exports.sendPush = onDocumentCreated(
  'users/{uid}/notifications/{id}',
  async (event) => {
    const { title, body } = event.data.data();
    const user = await getFirestore().doc(`users/${event.params.uid}`).get();
    const token = user.get('fcmToken');
    if (!token) return;
    await getMessaging().send({ token, notification: { title, body } });
  },
);
