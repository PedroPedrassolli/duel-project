import { groupByEra } from "../eras/eras.ts";
import { useEras } from "../eras/useEras.ts";
import type { Pack } from "./api.ts";

type Props = {
  packs: Pack[];
  value: string;
  onChange: (value: string) => void;
};

export function PackField({ packs, value, onChange }: Props) {
  const eras = useEras();
  return (
    <div className="field">
      <label htmlFor="pack">Pacote</label>
      <select id="pack" value={value} onChange={(event) => onChange(event.target.value)}>
        <option value="">Todos</option>
        {groupByEra(eras, packs, (pack) => pack.era).map(({ id, name, items }) => {
          const options = items.map((pack) => (
            <option key={pack.id} value={pack.id}>
              {pack.name}
            </option>
          ));
          return id === "" ? (
            options
          ) : (
            <optgroup key={id} label={name}>
              {options}
            </optgroup>
          );
        })}
      </select>
    </div>
  );
}
