import { CardImage } from "../catalog/CardImage.tsx";
import { cardRange, lastEra } from "../eras/eras.ts";
import { ERA_ICONS } from "../eras/icons.ts";
import { useEras } from "../eras/useEras.ts";

export function AuthCall() {
  const eras = useEras();
  const fan = [ERA_ICONS.dm, ERA_ICONS["5ds"], ERA_ICONS[lastEra(eras).id]];
  return (
    <div className="sign-in-call">
      <p className="sign-in-headline">Duele com as cartas {cardRange(eras)}</p>
      <p className="lead">
        Monte seu deck e enfrente os personagens do anime ou os seus amigos, direto no navegador.
      </p>
      <ul className="sign-in-fan" aria-hidden="true">
        {fan.map((card) => (
          <li key={card.image}>
            <CardImage card={card} size="m" width={268} height={391} lazy />
          </li>
        ))}
      </ul>
    </div>
  );
}
