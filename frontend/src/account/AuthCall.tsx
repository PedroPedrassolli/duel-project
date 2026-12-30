import { CARD_RANGE } from "../brand.ts";
import { CardImage } from "../catalog/CardImage.tsx";
import { ERA_ICONS } from "../eras/icons.ts";

const FAN = [ERA_ICONS.dm, ERA_ICONS["5ds"], ERA_ICONS.vrains];

export function AuthCall() {
  return (
    <div className="sign-in-call">
      <p className="sign-in-headline">Duele com as cartas {CARD_RANGE}</p>
      <p className="lead">
        Monte seu deck e enfrente os personagens do anime ou os seus amigos, direto no navegador.
      </p>
      <ul className="sign-in-fan" aria-hidden="true">
        {FAN.map((card) => (
          <li key={card.image}>
            <CardImage card={card} size="m" width={268} height={391} lazy />
          </li>
        ))}
      </ul>
    </div>
  );
}
