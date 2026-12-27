export function LitMark({ text }: { text?: string }) {
  return (
    <>
      <span className="lit-mark" aria-hidden="true">
        ✦
      </span>
      {text && <span className="visually-hidden">({text})</span>}
    </>
  );
}
