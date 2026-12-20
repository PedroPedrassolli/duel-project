export type Shortcut = "main" | "close";

export type KeyPress = {
  key: string;
  target: string;
  modalOpen: boolean;
  repeat: boolean;
  withModifier: boolean;
};

const FIELDS = new Set(["INPUT", "SELECT", "TEXTAREA"]);
const CONTROLS = new Set([...FIELDS, "A", "BUTTON", "SUMMARY"]);

export function shortcutFor(press: KeyPress): Shortcut | null {
  if (press.modalOpen || press.repeat || press.withModifier) return null;
  if (press.key === " " && !CONTROLS.has(press.target)) return "main";
  if (press.key === "Escape" && !FIELDS.has(press.target)) return "close";
  return null;
}
