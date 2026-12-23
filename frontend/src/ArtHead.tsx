import type { ReactNode } from "react";
import { CardImage } from "./catalog/CardImage.tsx";

export type Art = { image?: number };

export function ArtHead(props: {
  id: string;
  kicker: string;
  name: string;
  art?: Art;
  children?: ReactNode;
}) {
  return (
    <header className="art-head">
      {props.art && (
        <span className="art-head-image card-art" aria-hidden="true">
          <CardImage
            card={props.art}
            size="m"
            width={268}
            height={391}
            sizes="34rem"
            ifMissing="nothing"
          />
        </span>
      )}
      <h2 id={props.id}>
        <span className="hero-kicker">{props.kicker}</span>{" "}
        <span className="art-head-name">{props.name}</span>
      </h2>
      {props.children}
    </header>
  );
}
