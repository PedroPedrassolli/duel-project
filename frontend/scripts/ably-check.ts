import { readFile } from "node:fs/promises";
import { createClient } from "@ably/pubsub-device";

const [file = "", userId = ""] = process.argv.slice(2);
const tokenRequest = JSON.parse(await readFile(file, "utf8"));

const client = createClient({
  clientId: userId,
  authCallback: (_params, callback) => callback(null, tokenRequest),
});
const fail = (reason: unknown) => {
  console.log(`recusado: ${String(reason)}`);
  process.exit(1);
};
client.connection.on((change) => {
  if (change.current !== "connecting" && change.current !== "connected") fail(change.reason);
});
setTimeout(() => fail("o evento não chegou em 20 segundos"), 20_000);

await client.channels.get(`private:user:${userId}`).subscribe((message) => {
  console.log(`chegou: ${message.name} ${message.data}`);
  process.exit(0);
});
console.log("conectado");
