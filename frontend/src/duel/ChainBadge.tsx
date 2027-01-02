export function ChainBadge({ links }: { links?: number[] }) {
  if (!links) return null;
  return (
    <span className="chain-badge">
      <span className="visually-hidden">{links.length === 1 ? "Elo " : "Elos "}</span>
      {links.join(" e ")}
    </span>
  );
}
