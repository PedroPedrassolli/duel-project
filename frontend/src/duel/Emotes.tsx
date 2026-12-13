import { useState } from "react";
import { PlainDialog } from "../PlainDialog.tsx";
import { EMOTES } from "./emotes.ts";

export function EmotePicker(props: {
  pending: boolean;
  error?: string;
  onSend: (emote: string) => void;
}) {
  const [open, setOpen] = useState(false);
  return (
    <>
      <button type="button" className="secondary" onClick={() => setOpen(true)}>
        Frases
      </button>
      <PlainDialog id="emotes-title" title="Frases" open={open} onClose={() => setOpen(false)}>
        <div className="emote-list">
          {EMOTES.map((item) => (
            <button
              key={item.key}
              type="button"
              disabled={props.pending}
              onClick={() => {
                props.onSend(item.key);
                setOpen(false);
              }}
            >
              {item.text}
            </button>
          ))}
        </div>
      </PlainDialog>
      {props.error && (
        <p role="alert" className="form-error duel-bar-error">
          {props.error}
        </p>
      )}
    </>
  );
}
