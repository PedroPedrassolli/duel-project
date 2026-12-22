import { useSession } from "./account/api.ts";

export const BRAND = "Duel Project";

export const useNewEras = () => useSession().data?.new_eras ?? false;
