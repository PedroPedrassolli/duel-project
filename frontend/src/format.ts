export const formatNumber = (value: number) => value.toLocaleString("pt-BR");

export function sentence(message: string) {
  return `${message.charAt(0).toUpperCase()}${message.slice(1)}.`;
}

export const signedDp = (value: number) =>
  `${value < 0 ? "−" : "+"}${formatNumber(Math.abs(value))} DP`;
