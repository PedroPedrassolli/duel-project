import type { Switch } from "./api.ts";
import { useSession } from "./account/api.ts";

export const useMaintenance = (key: Switch) => useSession().data?.maintenance?.[key];
