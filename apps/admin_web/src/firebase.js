import { initializeApp, getApps } from 'firebase/app';
import { getAuth, createUserWithEmailAndPassword, signOut } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';

export const SCHOOL_ID = import.meta.env.VITE_SCHOOL_ID || 'montfort_nagpur';

export const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || 'AIzaSyASHZ00SoszGVgwY0-GjEwnVFDOAsji8o0',
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'bus-tracking-app-baaeb.firebaseapp.com',
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID || 'bus-tracking-app-baaeb',
  storageBucket:
    import.meta.env.VITE_FIREBASE_STORAGE_BUCKET || 'bus-tracking-app-baaeb.firebasestorage.app',
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '106748719284',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || '1:106748719284:web:c09b5de3aedc3ac505e7e1',
};

const app = getApps().find((a) => a.name === '[DEFAULT]') || initializeApp(firebaseConfig);
export const auth = getAuth(app);
export const db = getFirestore(app);

// Secondary Firebase app used solely to create Driver/Parent Auth accounts
// without signing the admin out of the primary session.
const SECONDARY_NAME = 'user-provisioning';
const secondaryApp =
  getApps().find((a) => a.name === SECONDARY_NAME) || initializeApp(firebaseConfig, SECONDARY_NAME);
const secondaryAuth = getAuth(secondaryApp);

export async function provisionAuthUser(email, password) {
  const credential = await createUserWithEmailAndPassword(secondaryAuth, email.trim(), password);
  const uid = credential.user.uid;
  await signOut(secondaryAuth);
  return uid;
}
