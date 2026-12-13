import type { DuelEvent } from "./api.ts";
import { describe } from "./log.ts";
import type { SideProps } from "./side.ts";

export function DuelLog(props: SideProps & { events: DuelEvent[] }) {
  const lines = props.events.flatMap((event) => {
    const text = describe(event, props);
    return text ? [{ id: event.id, text: text.replace(/\.\.$/, ".") }] : [];
  });
  return (
    <section className="duel-log" aria-labelledby="log-title">
      <h2 id="log-title">Histórico</h2>
      {lines.length === 0 ? (
        <p className="pick-count">Nada aconteceu ainda.</p>
      ) : (
        <ol tabIndex={0} aria-labelledby="log-title" aria-live="polite" aria-relevant="additions">
          {lines.reverse().map((line) => (
            <li key={line.id}>{line.text}</li>
          ))}
        </ol>
      )}
    </section>
  );
}
