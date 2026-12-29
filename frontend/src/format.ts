export const formatNumber = (value: number) => value.toLocaleString("pt-BR");

export const count = (value: number, one: string, many: string) =>
  `${formatNumber(value)} ${value === 1 ? one : many}`;

const conjunction = new Intl.ListFormat("pt-BR", { type: "conjunction" });

export const listNames = (names: string[]) => conjunction.format(names);

export function sentence(message: string) {
  return `${message.charAt(0).toUpperCase()}${message.slice(1)}.`;
}
