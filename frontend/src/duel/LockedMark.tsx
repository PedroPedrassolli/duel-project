export const LockedMark = ({ on }: { on?: boolean }) =>
  on ? (
    <span className="locked-mark" role="img" aria-label="Zona travada">
      <svg viewBox="0 0 24 24" aria-hidden="true">
        <path d="M5 5l14 14M19 5L5 19" />
      </svg>
    </span>
  ) : null;
