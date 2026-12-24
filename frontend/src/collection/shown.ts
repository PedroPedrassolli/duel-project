export const SHOWN = {
  "": { label: "Tenho", keep: (owned: boolean) => owned },
  faltam: { label: "Faltam", keep: (owned: boolean) => !owned },
  todas: { label: "Todas", keep: () => true },
};

export type Shown = keyof typeof SHOWN;

export function shownFromQuery(query: URLSearchParams): Shown {
  const value = query.get("ver") ?? "";
  return Object.hasOwn(SHOWN, value) ? (value as Shown) : "";
}
