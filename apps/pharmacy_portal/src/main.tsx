import { initializeWebsiteLanguage } from "./features/localization/websiteLanguage";
import { initializeWebsiteTheme } from "./features/theme/websiteTheme";
import React from "react";
import ReactDOM from "react-dom/client";
import { App } from "./App";
import "./styles/fonts.css";
import "./styles/global.css";
import "./styles/intro.css";
import "./styles/product.css";
import "./styles/patient-search.css";
import "./styles/legal-document.css";
import "./styles/workflow.css";

initializeWebsiteTheme();
initializeWebsiteLanguage();

ReactDOM.createRoot(document.getElementById("root")!).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);

if (import.meta.env.PROD && "serviceWorker" in navigator) {
  window.addEventListener("load", () => {
    void navigator.serviceWorker.register("/sw.js");
  });
}
