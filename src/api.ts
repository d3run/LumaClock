import { invoke } from "@tauri-apps/api/core";
import type { Bootstrap, ClockPreferences } from "./types";

export async function getBootstrap(): Promise<Bootstrap> {
  return invoke<Bootstrap>("get_bootstrap");
}

export function call<T = unknown>(command: string, args?: Record<string, unknown>): Promise<T> {
  return invoke<T>(command, args);
}

export function isPreferences(value: unknown): value is ClockPreferences {
  return (
    typeof value === "object" &&
    value !== null &&
    "fontSize" in value &&
    "textColor" in value &&
    "savedStyles" in value
  );
}

/** Fire a preference-changing command; the backend broadcasts the result to every window. */
export async function mutate(command: string, args?: Record<string, unknown>): Promise<ClockPreferences | null> {
  const result = await call<unknown>(command, args);
  return isPreferences(result) ? result : null;
}

export async function subscribePreferences(handler: (preferences: ClockPreferences) => void): Promise<() => void> {
  const { listen } = await import("@tauri-apps/api/event");
  const unlisten = await listen<ClockPreferences>("preferences-changed", (event) => {
    handler(event.payload);
  });
  return unlisten;
}
