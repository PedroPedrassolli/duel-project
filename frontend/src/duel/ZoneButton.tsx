import type { Props } from "./boardTypes.ts";

export function ZoneButton(props: Props & { place: string; pressed?: boolean }) {
  const zone = props.zones?.free.get(props.place);
  if (!zone || !props.onZone) return null;
  const suggested = props.zones?.suggested === props.place;
  return (
    <button
      type="button"
      className="zone-pick"
      aria-label={suggested ? `${zone.label} (sugerida)` : zone.label}
      aria-pressed={props.pressed}
      onClick={() => props.onZone?.(props.place)}
    />
  );
}
