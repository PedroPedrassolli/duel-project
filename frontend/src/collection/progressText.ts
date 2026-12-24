import { formatNumber } from "../format.ts";
import type { Progress } from "./api.ts";

const percent = new Intl.NumberFormat("pt-BR", { maximumFractionDigits: 1 });

export const percentText = (value: number) => `${percent.format(value)}%`;

export const progressText = ({ owned, cards, percent: value }: Progress) =>
  `${formatNumber(owned)} de ${formatNumber(cards)} (${percentText(value)})`;
