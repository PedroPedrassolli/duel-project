import { useEffect } from "react";
import { shortcutFor } from "./shortcuts.ts";

export function DuelShortcuts(props: { onMain: () => void; onClose: () => void }) {
  const { onMain, onClose } = props;
  useEffect(() => {
    function onKey(event: KeyboardEvent) {
      const shortcut = shortcutFor({
        key: event.key,
        target: event.target instanceof Element ? event.target.tagName : "",
        modalOpen: document.querySelector("dialog:modal") !== null,
        repeat: event.repeat,
        withModifier: event.ctrlKey || event.altKey || event.metaKey,
      });
      if (!shortcut) return;
      event.preventDefault();
      if (shortcut === "main") onMain();
      else onClose();
    }
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [onMain, onClose]);
  return null;
}
