export function OwnedCopies({ copies }: { copies: number | undefined }) {
  let text = "Contando as suas cópias…";
  if (copies === 0) text = "Você ainda não tem esta carta.";
  else if (copies) text = `Você tem ${copies} ${copies === 1 ? "cópia" : "cópias"}.`;
  return <p className="detail-owned">{text}</p>;
}
