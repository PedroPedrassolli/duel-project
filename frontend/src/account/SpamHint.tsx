import { useBrand } from "../brand.ts";

export function SpamHint() {
  return <>Não chegou? Procure por “{useBrand()}” no spam ou no lixo eletrônico.</>;
}
