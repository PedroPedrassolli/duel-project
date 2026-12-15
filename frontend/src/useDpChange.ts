import { useState } from "react";

export type DpChange = { id: number; amount: number };

export function useDpChange(value: number, from = value): [DpChange | null, () => void] {
  const [last, setLast] = useState(from);
  const [change, setChange] = useState<DpChange | null>(null);
  if (value !== last) {
    setLast(value);
    setChange({ id: (change?.id ?? 0) + 1, amount: value - last });
  }
  return [change, () => setChange(null)];
}
