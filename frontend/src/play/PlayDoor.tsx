import { useId } from "react";
import { Link } from "react-router";
import { CardImage } from "../catalog/CardImage.tsx";

export function PlayDoor(props: {
  kicker: string;
  title: string;
  text: string;
  to: string;
  action: string;
  art: number;
}) {
  const id = useId();
  return (
    <section className="play-door" aria-labelledby={id}>
      <span className="play-door-art card-art" aria-hidden="true">
        <CardImage
          card={{ image: props.art }}
          size="m"
          width={268}
          height={391}
          sizes="(width >= 60rem) 24rem, 100vw"
          ifMissing="nothing"
        />
      </span>
      <h2 id={id} aria-label={`${props.kicker}: ${props.title}`}>
        <span className="hero-kicker">{props.kicker}</span>
        <span className="play-door-title">{props.title}</span>
      </h2>
      <p>{props.text}</p>
      <Link className="cta secondary" to={props.to}>
        {props.action}
      </Link>
    </section>
  );
}
