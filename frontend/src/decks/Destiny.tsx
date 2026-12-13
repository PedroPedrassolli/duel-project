export function Destiny(props: { checked: boolean; onChange: () => void }) {
  return (
    <label className="choice destiny">
      <input type="checkbox" checked={props.checked} onChange={props.onChange} />
      Destiny
    </label>
  );
}
