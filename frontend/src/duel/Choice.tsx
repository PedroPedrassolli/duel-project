export function Choice(props: {
  label: string;
  detail?: string | null;
  disabled?: boolean;
  onClick: () => void;
}) {
  return (
    <button type="button" disabled={props.disabled} onClick={props.onClick}>
      {props.label}
      {props.detail && <span className="choice-detail">{props.detail}</span>}
    </button>
  );
}
