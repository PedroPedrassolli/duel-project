import { useSession } from "./account/api.ts";

export const BRAND = "Duel Project";

export const useNewEras = () => useSession().data?.new_eras ?? false;

export const useDmEra = () => useSession().data?.dm_era ?? false;

export const useCardRange = () => (useNewEras() ? "do primeiro anime até o Arc-V" : "da era GX");
