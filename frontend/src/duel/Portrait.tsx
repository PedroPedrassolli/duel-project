import { imageUrl } from "../catalog/cards.ts";
import { initial } from "./lpGauge.ts";

export function Portrait({ name, image }: { name: string; image?: number }) {
  return (
    <span className="side-portrait" aria-hidden="true">
      {image ? <img src={imageUrl(image, "p")} alt="" decoding="async" /> : initial(name)}
    </span>
  );
}
