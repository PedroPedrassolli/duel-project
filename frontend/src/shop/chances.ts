export const RARITIES: Record<string, string> = {
  common: "Comum",
  rare: "Rara",
  super_rare: "Super rara",
  ultra_rare: "Ultra rara",
};

const percent = (part: number, whole: number) =>
  `${(whole ? (part * 100) / whole : 0).toLocaleString("pt-BR", { maximumFractionDigits: 1 })}%`;

export function chances(weights: Record<string, number>) {
  const total = Object.values(weights).reduce((sum, weight) => sum + weight, 0);
  const rares = Object.entries(weights).filter(([rarity]) => rarity !== "common");
  const rareTotal = rares.reduce((sum, [, weight]) => sum + weight, 0);
  return {
    total,
    card: Object.entries(weights).map(
      ([rarity, weight]) => `${RARITIES[rarity]} ${percent(weight, total)}`,
    ),
    last: rares.map(([rarity, weight]) => `${RARITIES[rarity]} ${percent(weight, rareTotal)}`),
  };
}
