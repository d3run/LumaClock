import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import { AppProvider } from "./state";
import { ClockView } from "./ClockView";
import { SettingsView } from "./SettingsView";
import "./styles.css";

const params = new URLSearchParams(window.location.search);
const view = params.get("view") === "clock" ? "clock" : "settings";
document.documentElement.dataset.view = view;
if (view === "clock") {
  document.documentElement.classList.add("view-clock");
}

const container = document.getElementById("root");
if (container) {
  createRoot(container).render(
    <StrictMode>
      <AppProvider fallback={null}>
        {view === "clock" ? <ClockView /> : <SettingsView />}
      </AppProvider>
    </StrictMode>,
  );
}
