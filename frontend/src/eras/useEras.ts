import { useSession } from "../account/api.ts";
import { shownEras } from "./eras.ts";

export const useEras = () => shownEras(useSession().data?.eras);
