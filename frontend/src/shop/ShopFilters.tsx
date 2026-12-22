import { Choices } from "../catalog/Choices.tsx";
import { EraTabs } from "../eras/EraTabs.tsx";
import { PACK_SORTS, PACK_STATUSES, type PackFilters } from "./filters.ts";

type Props = {
  filters: PackFilters;
  onChange: (change: Partial<PackFilters>) => void;
  onReset: () => void;
  status: string;
  eras: boolean;
};

export function ShopFilters({ filters, onChange, onReset, status, eras }: Props) {
  const active = Object.values(filters).some(Boolean);
  return (
    <form
      className="filters shop-filters"
      role="search"
      aria-label="Filtrar pacotes"
      onSubmit={(event) => event.preventDefault()}
    >
      {eras && <EraTabs value={filters.era} onChange={(era) => onChange({ era })} />}
      <div className="filter-bar">
        <div className="search-field">
          <label htmlFor="pack-search" className="visually-hidden">
            Buscar pacote ou carta
          </label>
          <svg viewBox="0 0 24 24" aria-hidden="true">
            <circle cx="11" cy="11" r="7" />
            <path d="m20 20-3.5-3.5" />
          </svg>
          <input
            id="pack-search"
            type="search"
            placeholder="Pacote ou carta"
            enterKeyHint="search"
            autoCorrect="off"
            autoCapitalize="off"
            spellCheck={false}
            value={filters.q}
            onChange={(event) => onChange({ q: event.target.value })}
          />
        </div>
        <label htmlFor="pack-sort" className="visually-hidden">
          Ordenar
        </label>
        <select
          id="pack-sort"
          className="shop-sort"
          value={filters.sort}
          onChange={(event) => onChange({ sort: event.target.value as PackFilters["sort"] })}
        >
          {Object.entries(PACK_SORTS).map(([value, text]) => (
            <option key={value} value={value}>
              {text}
            </option>
          ))}
        </select>
      </div>
      <div className="filter-chips">
        <div className="shop-chips">
          <Choices
            name="pack-status"
            title="Situação"
            value={filters.status}
            options={PACK_STATUSES}
            onChange={(value) => onChange({ status: value as PackFilters["status"] })}
          />
          <label className="choice">
            <input
              type="checkbox"
              checked={filters.missing}
              onChange={(event) => onChange({ missing: event.target.checked })}
            />
            Com cartas que faltam
          </label>
        </div>
        <button type="button" className="reset link-button" disabled={!active} onClick={onReset}>
          Limpar filtros
        </button>
      </div>
      <p className="hint" role="status">
        {status}
      </p>
    </form>
  );
}
