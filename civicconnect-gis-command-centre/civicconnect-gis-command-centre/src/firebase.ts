/// <reference types="vite/client" />
import { initializeApp, getApps } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';
import { getStorage } from 'firebase/storage';

const config = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || 'AIzaSyB7FLS8cKnj6MFafGRkf3NgeWRmsb68SAE',
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'civiccoonect.firebaseapp.com',
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID || 'civiccoonect',
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET || 'civiccoonect.firebasestorage.app',
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '105675815790',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || '1:105675815790:web:4de30ba4007dc8ab769f7f',
};

export const firebaseConfigured = Boolean(config.apiKey && config.projectId && config.appId);
export const firebaseApp = firebaseConfigured ? (getApps()[0] ?? initializeApp(config)) : null;
export const auth = firebaseApp ? getAuth(firebaseApp) : null;
export const db = firebaseApp ? getFirestore(firebaseApp) : null;
export const storage = firebaseApp ? getStorage(firebaseApp) : null;
