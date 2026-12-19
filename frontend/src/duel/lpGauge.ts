export const FULL_LP = 8000;

export function lpPercent(lp: number) {
  const share = Math.min(1, Math.max(0, lp / FULL_LP));
  return Math.round(share * 10_000) / 100;
}

export function initial(name: string) {
  return Array.from(name.trim())[0]?.toLocaleUpperCase("pt-BR") ?? "?";
}
