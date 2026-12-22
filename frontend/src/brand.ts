import { useSession } from "./account/api.ts";

export const useNewEras = () => useSession().data?.new_eras ?? false;

export const brandName = (newEras: boolean) => (newEras ? "Duel Project" : "GX Project");

export const useBrand = () => brandName(useNewEras());
