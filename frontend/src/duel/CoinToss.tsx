import type { DuelEvent } from "./api.ts";

export function CoinToss({ event, names }: { event?: DuelEvent; names: string[] }) {
  if (!event) return null;
  return (
    <div key={event.id} className="coin-toss" aria-hidden="true">
      <strong>{names[Number(event.team)]}</strong>
      {(event.results as number[]).map((heads, index) => (
        <span key={index} className="coin">
          <span>{heads ? "Cara" : "Coroa"}</span>
        </span>
      ))}
    </div>
  );
}
