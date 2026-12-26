import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { Bytes, Timestamp, arrayRemove, arrayUnion, collection, deleteDoc, doc, getDoc, getDocs, orderBy, query, serverTimestamp, setDoc, updateDoc, where } from 'firebase/firestore';

let o;
const db = (id, t = {}) => o.authenticatedContext(id, t).firestore();
const saat = n => Timestamp.fromMillis(Date.now() + n * 3600e3);
const kayit = (e = {}) => ({ tur: 'not', veri: { metin: 'a' }, guncel: 1, silindi: false, yapan: 'x', g: serverTimestamp(), ...e });

before(async () => { o = await initializeTestEnvironment({ projectId: 'demo-bebegim', firestore: { rules: readFileSync('firestore.rules', 'utf8'), host: '127.0.0.1', port: 8080 } }); });
after(() => o.cleanup());
beforeEach(async () => {
  await o.clearFirestore();
  await o.withSecurityRulesDisabled(async c => {
    const f = c.firestore();
    await setDoc(doc(f, 'families/F'), { members: ['anne'] });
    await setDoc(doc(f, 'families/F/items/1'), { tur: 'not', veri: {}, guncel: 1, g: saat(-1) });
    await setDoc(doc(f, 'families/F/photos/1'), { b: Bytes.fromUint8Array(new Uint8Array(4)) });
    await setDoc(doc(f, 'invites/ABCD2345'), { familyId: 'F', createdBy: 'anne', expiresAt: saat(5) });
    await setDoc(doc(f, 'invites/ESKI2345'), { familyId: 'F', createdBy: 'anne', expiresAt: saat(-1) });
    await setDoc(doc(f, 'invites/BASKA234'), { familyId: 'G', createdBy: 'z', expiresAt: saat(5) });
    await setDoc(doc(f, 'admins/yonetici@ornek.com'), {});
  });
});

test('yabancı ve giriş yapmamış kişi hiçbir aile verisini göremez', async () => {
  for (const f of [db('yabanci'), o.unauthenticatedContext().firestore()]) {
    await assertFails(getDoc(doc(f, 'families/F')));
    await assertFails(getDocs(collection(f, 'families/F/items')));
    await assertFails(getDoc(doc(f, 'families/F/photos/1')));
    await assertFails(setDoc(doc(f, 'families/F/items/2'), kayit()));
    await assertFails(getDocs(collection(f, 'families')));
    await assertFails(getDocs(collection(f, 'invites')));
  }
});
test('üye okur, yazar ve eşitleme sorgusunu çalıştırır', async () => {
  const f = db('anne');
  await assertSucceeds(setDoc(doc(f, 'families/F/items/2'), kayit()));
  await assertSucceeds(getDocs(query(collection(f, 'families/F/items'), where('g', '>', saat(-3)), orderBy('g'))));
  await assertSucceeds(setDoc(doc(f, 'families/F/photos/2'), { b: Bytes.fromUint8Array(new Uint8Array(1000)) }));
  await assertFails(setDoc(doc(f, 'families/F/photos/3'), { b: Bytes.fromUint8Array(new Uint8Array(950000)) }));
  await assertFails(setDoc(doc(f, 'families/F/items/3'), kayit({ g: saat(-9) })));
});
test('geçerli davetle ikinci ebeveyn katılır, üçüncü kişi katılamaz', async () => {
  const kat = (f, u, k) => updateDoc(doc(f, 'families/F'), { members: arrayUnion(u), inviteCode: k });
  await assertFails(kat(db('baba'), 'baba', 'YOKK2345'));
  await assertFails(kat(db('baba'), 'baba', 'ESKI2345'));
  await assertFails(kat(db('baba'), 'baba', 'BASKA234'));
  await assertFails(kat(db('baba'), 'baskasi', 'ABCD2345'));
  await assertSucceeds(kat(db('baba'), 'baba', 'ABCD2345'));
  await assertSucceeds(getDocs(collection(db('baba'), 'families/F/items')));
  await assertFails(kat(db('ucuncu'), 'ucuncu', 'ABCD2345'));
  await assertFails(updateDoc(doc(db('baba'), 'families/F'), { members: ['baba'] }));
  await assertFails(updateDoc(doc(db('baba'), 'families/F'), { members: arrayUnion('dost') }));
  await assertSucceeds(updateDoc(doc(db('baba'), 'families/F'), { members: arrayRemove('baba') }));
  await assertFails(getDocs(collection(db('baba'), 'families/F/items')));
});
test('davet yalnızca üye tarafından ve kısa süreli açılır', async () => {
  const d = (s, u = 'anne') => ({ familyId: 'F', createdBy: u, expiresAt: saat(s) });
  await assertSucceeds(setDoc(doc(db('anne'), 'invites/YENI2345'), d(24)));
  await assertFails(setDoc(doc(db('anne'), 'invites/UZUN2345'), d(24 * 30)));
  await assertFails(setDoc(doc(db('anne'), 'invites/KISA'), d(24)));
  await assertFails(setDoc(doc(db('yabanci'), 'invites/HIRS2345'), d(24, 'yabanci')));
});
test('aile kurma ve silme', async () => {
  await assertSucceeds(setDoc(doc(db('yeni'), 'families/N'), { members: ['yeni'] }));
  await assertFails(setDoc(doc(db('yeni'), 'families/M'), { members: ['yeni', 'anne'] }));
  await assertFails(deleteDoc(doc(db('yeni'), 'families/F')));
  await assertSucceeds(deleteDoc(doc(db('anne'), 'families/F')));
});
test('uygulamanın gerçek akışı: kur, davet et, katıl, ayrıl', async () => {
  const a = db('a'), b = db('b');
  await assertSucceeds(setDoc(doc(a, 'families/Z'), { members: ['a'], createdAt: serverTimestamp() }));
  await assertSucceeds(setDoc(doc(a, 'invites/ZZZZ2345'), { familyId: 'Z', createdBy: 'a', expiresAt: saat(24) }));
  await assertSucceeds(updateDoc(doc(b, 'families/Z'), { members: arrayUnion('b'), inviteCode: 'ZZZZ2345' }));
  await assertSucceeds(updateDoc(doc(b, 'families/Z'), { members: arrayRemove('b') }));
  await assertSucceeds(updateDoc(doc(b, 'families/Z'), { members: arrayUnion('b'), inviteCode: 'ZZZZ2345' }));
});
test('kullanıcı kaydı kişiye özeldir', async () => {
  await assertSucceeds(setDoc(doc(db('anne'), 'users/anne'), { familyId: 'F' }));
  await assertFails(getDoc(doc(db('yabanci'), 'users/anne')));
});
test('video içeriğini yalnızca e-postası doğrulanmış yönetici değiştirir', async () => {
  const y = { email: 'yonetici@ornek.com', email_verified: true };
  await assertSucceeds(setDoc(doc(db('y', y), 'content/1'), { ad: 'x' }));
  await assertFails(setDoc(doc(db('y', { ...y, email_verified: false }), 'content/2'), { ad: 'x' }));
  await assertFails(setDoc(doc(db('anne', { email: 'a@b.c', email_verified: true }), 'content/2'), { ad: 'x' }));
  await assertSucceeds(getDocs(collection(db('anne'), 'content')));
  await assertFails(setDoc(doc(db('anne'), 'admins/a@b.c'), {}));
});
