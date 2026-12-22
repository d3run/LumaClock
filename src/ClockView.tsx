import { useCallback, useEffect, useRef, useState } from "react";
import type { PointerEvent as ReactPointerEvent, MouseEvent as ReactMouseEvent } from "react";
import { ClockFace } from "./ClockFace";
import { formatDisplay } from "./clock";
import { useApp } from "./state";
import { LIMITS, type SavedStylePosition } from "./types";

type Edge = "n" | "s" | "e" | "w" | "ne" | "nw" | "se" | "sw";

const EDGES: Edge[] = ["n", "s", "e", "w", "ne", "nw", "se", "sw"];

const H_SIGN: Record<Edge, number> = { n: 0, s: 0, e: 1, w: -1, ne: 1, nw: -1, se: 1, sw: -1 };
const V_SIGN: Record<Edge, number> = { n: -1, s: 1, e: 0, w: 0, ne: -1, nw: -1, se: 1, sw: 1 };

interface DragState {
  edge: Edge;
  startX: number;
  startY: number;
  startFont: number;
  startW: number;
  startH: number;
  originX: number;
  originY: number;
  currentFont: number;
}

export function ClockView() {
  const { prefs, boot, run, invoke } = useApp();
  const [now, setNow] = useState(() => new Date());
  const [resizeFont, setResizeFont] = useState<number | null>(null);
  const rootRef = useRef<HTMLDivElement>(null);
  const dragRef = useRef<DragState | null>(null);
  const draggingRef = useRef(false);
  const reportRef = useRef<() => void>(() => {});

  // Tick on the second boundary (or the minute boundary when nothing ticks each second).
  useEffect(() => {
    let timer = 0;
    const perSecond = prefs.showSeconds || prefs.blinkColon;
    const schedule = () => {
      const period = perSecond ? 1000 : 60000;
      const delay = period - (Date.now() % period) + 8;
      timer = window.setTimeout(() => {
        setNow(new Date());
        schedule();
      }, delay);
    };
    schedule();
    return () => window.clearTimeout(timer);
  }, [prefs.showSeconds, prefs.blinkColon]);

  // Keep the native window exactly as large as the rendered face.
  useEffect(() => {
    const el = rootRef.current;
    if (!el) return;
    let raf = 0;
    const report = () => {
      if (draggingRef.current) return;
      const rect = el.getBoundingClientRect();
      const width = Math.ceil(rect.width);
      const height = Math.ceil(rect.height);
      if (width > 0 && height > 0) {
        invoke("resize_clock", { width, height }).catch(() => {});
      }
    };
    reportRef.current = report;
    const observer = new ResizeObserver(() => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(report);
    });
    observer.observe(el);
    report();
    return () => {
      observer.disconnect();
      cancelAnimationFrame(raf);
    };
  }, [invoke]);

  const finishDrag = useCallback(async () => {
    const state = dragRef.current;
    dragRef.current = null;
    draggingRef.current = false;
    if (state && state.currentFont !== state.startFont) {
      await run("commit_clock_resize", { fontSize: state.currentFont });
    }
    setResizeFont(null);
    requestAnimationFrame(() => reportRef.current());
  }, [run]);

  const beginResize = useCallback(
    async (edge: Edge, event: ReactPointerEvent) => {
      event.preventDefault();
      event.stopPropagation();
      if (prefs.lockPosition || event.button !== 0) return;
      const el = rootRef.current;
      if (!el) return;
      const rect = el.getBoundingClientRect();
      const startW = Math.max(40, Math.ceil(rect.width));
      const startH = Math.max(20, Math.ceil(rect.height));
      let origin: SavedStylePosition = { x: 0, y: 0 };
      try {
        origin = (await invoke<SavedStylePosition | null>("get_clock_origin")) ?? origin;
      } catch {
        // keep fallback origin
      }
      const state: DragState = {
        edge,
        startX: event.screenX,
        startY: event.screenY,
        startFont: prefs.fontSize,
        startW,
        startH,
        originX: origin.x,
        originY: origin.y,
        currentFont: prefs.fontSize,
      };
      dragRef.current = state;
      draggingRef.current = true;

      const onMove = (ev: PointerEvent) => {
        const current = dragRef.current;
        if (!current) return;
        const dx = ev.screenX - current.startX;
        const dy = ev.screenY - current.startY;
        const hs = H_SIGN[current.edge];
        const vs = V_SIGN[current.edge];
        const horizontal = (current.startW + hs * dx) / current.startW;
        const vertical = (current.startH + vs * dy) / current.startH;
        let factor = 1;
        if (hs !== 0 && vs !== 0) factor = (horizontal + vertical) / 2;
        else if (hs !== 0) factor = horizontal;
        else if (vs !== 0) factor = vertical;
        factor = Math.max(0.05, factor);
        const font = Math.min(
          LIMITS.fontSizeMax,
          Math.max(LIMITS.fontSizeMin, current.startFont * factor),
        );
        if (Math.abs(font - current.currentFont) < 0.01) return;
        current.currentFont = font;
        const actual = font / current.startFont;
        const width = current.startW * actual;
        const height = current.startH * actual;
        const x = current.originX + (hs < 0 ? current.startW - width : 0);
        const y = current.originY + (vs < 0 ? current.startH - height : 0);
        setResizeFont(font);
        invoke("resize_clock_frame", { width, height, x, y }).catch(() => {});
      };
      const onUp = () => {
        window.removeEventListener("pointermove", onMove);
        window.removeEventListener("pointerup", onUp);
        window.removeEventListener("pointercancel", onUp);
        void finishDrag();
      };
      window.addEventListener("pointermove", onMove);
      window.addEventListener("pointerup", onUp);
      window.addEventListener("pointercancel", onUp);
    },
    [finishDrag, invoke, prefs.fontSize, prefs.lockPosition],
  );

  const handlePointerDown = (event: ReactPointerEvent) => {
    if (event.button !== 0 || prefs.lockPosition) return;
    if ((event.target as HTMLElement).closest(".resize-handle")) return;
    event.preventDefault();
    invoke("start_clock_drag").catch(() => {});
  };

  const handleContextMenu = (event: ReactMouseEvent) => {
    event.preventDefault();
    invoke("show_clock_menu").catch(() => {});
  };

  const displayPrefs = resizeFont !== null ? { ...prefs, fontSize: resizeFont } : prefs;
  const display = formatDisplay(now, displayPrefs);
  const colonDimmed = prefs.blinkColon && Math.floor(now.getTime() / 1000) % 2 === 1;

  return (
    <div
      ref={rootRef}
      className={`clock-root${prefs.lockPosition ? " locked" : ""}`}
      onPointerDown={handlePointerDown}
      onContextMenu={handleContextMenu}
    >
      <ClockFace
        prefs={displayPrefs}
        display={display}
        colonDimmed={colonDimmed}
        families={boot.fontFamilies}
      />
      {!prefs.lockPosition &&
        EDGES.map((edge) => (
          <div
            key={edge}
            className={`resize-handle resize-${edge}`}
            onPointerDown={(event) => {
              void beginResize(edge, event);
            }}
          />
        ))}
    </div>
  );
}
