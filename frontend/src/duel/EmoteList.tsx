import { EMOTES } from "./emotes.ts";

export function EmoteList(props: { pending: boolean; onSend: (emote: string) => void }) {
  return (
    <div className="emote-list">
      {EMOTES.map((item) => (
        <button
          key={item.key}
          type="button"
          disabled={props.pending}
          onClick={() => props.onSend(item.key)}
        >
          {item.text}
        </button>
      ))}
    </div>
  );
}
