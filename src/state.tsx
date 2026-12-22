import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from "react";
import { call, getBootstrap, mutate, subscribePreferences } from "./api";
import { createL10n, type L10n } from "./i18n";
import type { Bootstrap, ClockPreferences } from "./types";

interface AppContextValue {
  boot: Bootstrap;
  prefs: ClockPreferences;
  l10n: L10n;
  /** Runs a preference-changing command and applies its returned preferences. */
  run: (command: string, args?: Record<string, unknown>) => Promise<ClockPreferences | null>;
  /** Runs any other command. */
  invoke: typeof call;
}

const AppContext = createContext<AppContextValue | null>(null);

export function AppProvider({
  children,
  fallback,
}: {
  children: ReactNode;
  fallback: ReactNode;
}) {
  const [boot, setBoot] = useState<Bootstrap | null>(null);
  const [prefs, setPrefs] = useState<ClockPreferences | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    let unlisten: (() => void) | undefined;
    (async () => {
      try {
        const bootstrap = await getBootstrap();
        if (!active) return;
        setBoot(bootstrap);
        setPrefs(bootstrap.preferences);
        unlisten = await subscribePreferences((next) => {
          if (active) setPrefs(next);
        });
        // Lets automation modes (`--diagnostics`, `--render`) wait for a ready window.
        await call("frontend_ready").catch(() => {});
      } catch (err) {
        if (active) setError(String(err));
      }
    })();
    return () => {
      active = false;
      unlisten?.();
    };
  }, []);

  const run = useCallback(async (command: string, args?: Record<string, unknown>) => {
    const result = await mutate(command, args);
    if (result) setPrefs(result);
    return result;
  }, []);

  const value = useMemo<AppContextValue | null>(() => {
    if (!boot || !prefs) return null;
    return {
      boot,
      prefs,
      l10n: createL10n(prefs.language, boot.platform),
      run,
      invoke: call,
    };
  }, [boot, prefs, run]);

  if (error) {
    return (
      <div className="boot-error" role="alert">
        LumaClock failed to start: {error}
      </div>
    );
  }
  if (!value) return <>{fallback}</>;
  return <AppContext.Provider value={value}>{children}</AppContext.Provider>;
}

export function useApp(): AppContextValue {
  const value = useContext(AppContext);
  if (!value) throw new Error("AppProvider is not ready");
  return value;
}
