const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;

async function main() {
  let last = null;
  let cleaned = 0;

  while (true) {
    let query = db.collection('users')
      .orderBy(admin.firestore.FieldPath.documentId())
      .limit(300);
    if (last) query = query.startAfter(last);

    const snap = await query.get();
    if (snap.empty) break;

    const batch = db.batch();
    let batchChanges = 0;
    for (const doc of snap.docs) {
      if (Object.prototype.hasOwnProperty.call(doc.data() || {}, 'password')) {
        batch.update(doc.ref, {password: FieldValue.delete()});
        batchChanges += 1;
      }
    }
    if (batchChanges > 0) await batch.commit();
    cleaned += batchChanges;
    last = snap.docs[snap.docs.length - 1];
    if (snap.size < 300) break;
  }

  console.log(`Removed legacy password fields from ${cleaned} user documents.`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
