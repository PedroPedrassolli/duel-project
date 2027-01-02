import type { QueryClient } from "@tanstack/react-query";
import { getSession, type Session } from "../api.ts";
import { downloadCatalogAgain } from "../catalog/api.ts";
import { queryKeys } from "../queryKeys.ts";

const KEPT = [queryKeys.session, queryKeys.catalog].map(([name]) => name);

async function refreshEverything(client: QueryClient) {
  await downloadCatalogAgain(client);
  await client.invalidateQueries({
    predicate: ({ queryKey }) => !KEPT.includes(String(queryKey[0])),
  });
}

export async function sessionWithEras({ client }: { client: QueryClient }): Promise<Session> {
  const before = client.getQueryData<Session>(queryKeys.session)?.eras;
  const session = await getSession();
  if (before && before.join() !== session.eras?.join()) void refreshEverything(client);
  return session;
}
