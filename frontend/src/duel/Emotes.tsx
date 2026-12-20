import { useState } from "react";
import { PlainDialog } from "../PlainDialog.tsx";
import { EmoteList } from "./EmoteList.tsx";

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
        <EmoteList
          pending={props.pending}
          onSend={(emote) => {
            props.onSend(emote);
            setOpen(false);
          }}
        />
      </PlainDialog>
      {props.error && (
        <p role="alert" className="form-error duel-bar-error">
          {props.error}
        </p>
      )}
    </>
  );
}
