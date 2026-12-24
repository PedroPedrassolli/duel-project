import "./packs.css";

type Props<Sort extends string> = {
  label: string;
  placeholder: string;
  q: string;
  sort: Sort;
  sorts: Record<Sort, string>;
  onChange: (change: { q?: string; sort?: Sort }) => void;
};

export function PackSearch<Sort extends string>(props: Props<Sort>) {
  return (
    <div className="filter-bar pack-search">
      <div className="search-field">
        <label htmlFor="pack-search" className="visually-hidden">
          {props.label}
        </label>
        <svg viewBox="0 0 24 24" aria-hidden="true">
          <circle cx="11" cy="11" r="7" />
          <path d="m20 20-3.5-3.5" />
        </svg>
        <input
          id="pack-search"
          type="search"
          placeholder={props.placeholder}
          enterKeyHint="search"
          autoCorrect="off"
          autoCapitalize="off"
          spellCheck={false}
          value={props.q}
          onChange={(event) => props.onChange({ q: event.target.value })}
        />
      </div>
      <label htmlFor="pack-sort" className="visually-hidden">
        Ordenar
      </label>
      <select
        id="pack-sort"
        value={props.sort}
        onChange={(event) => props.onChange({ sort: event.target.value as Sort })}
      >
        {Object.entries<string>(props.sorts).map(([value, text]) => (
          <option key={value} value={value}>
            {text}
          </option>
        ))}
      </select>
    </div>
  );
}
