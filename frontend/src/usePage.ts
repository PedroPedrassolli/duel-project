import { startTransition, useState } from "react";

export function usePage(size = 60) {
  const [limit, setLimit] = useState(size);
  return {
    limit,
    reset: () => setLimit(size),
    more: () => startTransition(() => setLimit((value) => value + size)),
  };
}
