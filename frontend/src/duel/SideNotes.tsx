import { useState } from "react";
import { PlainDialog } from "../PlainDialog.tsx";

export function SideNotes({ team, name, notes }: { team: number; name: string; notes: string[] }) {
  const [open, setOpen] = useState(false);
  const title = `Em vigor para ${name}`;
  return (
    <>
      <button
        type="button"
        className="side-notes"
        aria-label={`${title}: ${notes.length === 1 ? "1 efeito" : `${notes.length} efeitos`}`}
        onClick={() => setOpen(true)}
      >
        <span aria-hidden="true">{notes.length}</span>
      </button>
      <PlainDialog
        id={`side-notes-${team}`}
        title={title}
        open={open}
        onClose={() => setOpen(false)}
      >
        <ul className="side-notes-list">
          {notes.map((note) => (
            <li key={note}>{note}</li>
          ))}
        </ul>
      </PlainDialog>
    </>
  );
}
