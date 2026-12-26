import { useDmEra } from "../brand.ts";
import { eraName, JOINED_ERAS, SPLIT_ERAS, type Eras } from "./eras.ts";

export const useEras = (): Eras => (useDmEra() ? SPLIT_ERAS : JOINED_ERAS);

export function useEraName() {
  const eras = useEras();
  return (id: string | undefined) => eraName(eras, id);
}
