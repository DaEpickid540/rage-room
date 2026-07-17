// Injected into build/web/index.html at export time (see README.md and
// .github/workflows/deploy.yml). Uses the CDN ESM build directly since the
// exported page has no bundler -- functionally the same config as the
// npm-style snippet, just without a build step.
import { initializeApp } from "https://www.gstatic.com/firebasejs/10.13.0/firebase-app.js";
import { getAnalytics } from "https://www.gstatic.com/firebasejs/10.13.0/firebase-analytics.js";

const firebaseConfig = {
  apiKey: "AIzaSyDoZTc3Vftb_ZEDtGRBMgxlJiqT-5B-URA",
  authDomain: "game-suite-5d189.firebaseapp.com",
  projectId: "game-suite-5d189",
  storageBucket: "game-suite-5d189.firebasestorage.app",
  messagingSenderId: "130023825617",
  appId: "1:130023825617:web:1021639b84c2d05ccd25f0",
  measurementId: "G-PCBFPE5PZF"
};

const app = initializeApp(firebaseConfig);
getAnalytics(app);
