// Injected into build/web/index.html at export time (see README.md and
// .github/workflows/deploy.yml). Uses the CDN ESM build directly since the
// exported page has no bundler -- functionally the same config as the
// npm-style snippet, just without a build step.
import { initializeApp } from "https://www.gstatic.com/firebasejs/10.13.0/firebase-app.js";
import { getAnalytics } from "https://www.gstatic.com/firebasejs/10.13.0/firebase-analytics.js";

const firebaseConfig = {
  apiKey: "AIzaSyB5f2nBlBt5FiCSM5x3riCvTvdMJ7WHZ4o",
  authDomain: "rage-866a0.firebaseapp.com",
  projectId: "rage-866a0",
  storageBucket: "rage-866a0.firebasestorage.app",
  messagingSenderId: "201519986899",
  appId: "1:201519986899:web:9061e1e204a9ee66853c26",
  measurementId: "G-W6YSS9HGNR"
};

const app = initializeApp(firebaseConfig);
getAnalytics(app);
