import {getApp,getApps,initializeApp} from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-app.js';
import {browserLocalPersistence,indexedDBLocalPersistence,browserPopupRedirectResolver,initializeAuth,getAuth,onAuthStateChanged,GoogleAuthProvider,signInWithPopup,signOut} from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-auth.js';
// Reuse the site's one Firebase project and persisted default-app identity.
import {firebaseConfig} from '/invincible/shared/firebase-config.js';
const app=getApps().length?getApp():initializeApp(firebaseConfig);let auth;
try{auth=initializeAuth(app,{persistence:[browserLocalPersistence,indexedDBLocalPersistence],popupRedirectResolver:browserPopupRedirectResolver});}
catch(error){if(error.code!=='auth/already-initialized')throw error;auth=getAuth(app);}
window.shatranjAuth={
 observe:callback=>onAuthStateChanged(auth,callback),
 signIn:()=>signInWithPopup(auth,new GoogleAuthProvider()),
 signOut:()=>signOut(auth),
 token:user=>user.getIdToken()
};
window.dispatchEvent(new Event('shatranj-auth-ready'));
