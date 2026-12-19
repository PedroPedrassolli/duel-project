import type { CSSProperties } from "react";
import { imageUrl } from "./catalog/cards.ts";

export type Sleeve = { sleeve?: string; sleeve_image?: number };

export const SLEEVE_COLORS = [
  ["original", "Original"],
  ["arcano", "Arcano"],
  ["vermelho", "Vermelho"],
  ["amarelo", "Amarelo"],
  ["azul", "Azul"],
  ["verde", "Verde"],
  ["prata", "Prata"],
] as const;

export const characterSleeve = (id: string) => `personagem:${id}`;

export function sleeveLook(item: Sleeve | undefined) {
  const sleeve = item?.sleeve ?? "original";
  if (!sleeve.startsWith("personagem:")) return { className: `sleeve-${sleeve}` };
  const art = item?.sleeve_image && imageUrl(item.sleeve_image, "m");
  return {
    className: "sleeve-art",
    style: art ? ({ "--sleeve-art": `url("${art}")` } as CSSProperties) : undefined,
  };
}
