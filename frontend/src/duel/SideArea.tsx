import type { CSSProperties } from "react";
import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import type { DuelEvent, HandCard, Side } from "./api.ts";
import { chainLinksByPlace, pickVerb, targetPlaces } from "./actionable.ts";
import type { Props } from "./boardTypes.ts";
import { BANISHED, EXTRA, GRAVE, pileAt } from "./piles.ts";
import { CardView } from "./CardView.tsx";
import { Portrait } from "./Portrait.tsx";
import { lpPercent } from "./lpGauge.ts";
import { sleeveLook } from "../sleeve.ts";
import { LitMark } from "./LitMark.tsx";
import { LockedMark } from "./LockedMark.tsx";
import { SideNotes } from "./SideNotes.tsx";
import { cardKeys } from "./cardKeys.ts";

export function SideArea(
  props: Props & { side: Side; opponent?: boolean; onPile: (key: string) => void },
) {
  const { side } = props;
  const name = props.names[side.team] ?? "Duelista";
  const look = sleeveLook(props.sleeves?.[side.team]);
  const team = side.team;
  const label = (pile: string, own: string) => (props.opponent ? `${pile} de ${name}` : own);
  const lit = (place: string) => props.actionable?.has(`${team}-${place}`) || undefined;
  const usable = usableHint(props);
  const hint = (place: string) => lit(place) && <span className="visually-hidden">{usable}</span>;
  const graveLit = lit("16") ?? lit("32");
  const targets = targetPlaces(props.chain);
  const aimed = (place: string) => targets.has(`${team}-${place}`) || undefined;
  const free = (place: string) => props.zones?.free.has(`${team}-${place}`) || undefined;
  const suggested = (place: string) => props.zones?.suggested === `${team}-${place}` || undefined;
  const locked = new Set(side.locked?.map(([location, sequence]) => `${location}-${sequence}`));
  const pick = (place: string) => <ZoneButton {...props} place={`${team}-${place}`} />;
  const links = chainLinksByPlace(props.chain);
  const linkBadge = (place: string) => <ChainBadge links={links.get(`${team}-${place}`)} />;
  const open = (location: number) => () => props.onPile(pileAt(team, location));
  const field = (
    <div className="field-grid">
      <div
        className="zone field-zone pile-field"
        role="group"
        aria-label={`Campo de ${name}`}
        data-actionable={lit("8-5")}
        data-target={aimed("8-5")}
        data-free={free("8-5")}
        data-suggested={suggested("8-5")}
      >
        {side.field_spell && (
          <CardView
            key={side.field_spell.code}
            {...props}
            card={side.field_spell}
            place={`${team}-8-5`}
          />
        )}
        {pick("8-5")}
        {linkBadge("8-5")}
      </div>
      <ol className="zones monster-row" aria-label={`Monstros de ${name}`}>
        {side.monsters.map((card, index) => (
          <li
            key={index}
            className="zone"
            data-place={`${team}-4-${index}`}
            data-fresh={props.freshPlace === `${team}-4-${index}` || undefined}
            data-actionable={lit(`4-${index}`)}
            data-target={aimed(`4-${index}`)}
            data-free={free(`4-${index}`)}
            data-suggested={suggested(`4-${index}`)}
          >
            {card && (
              <CardView key={card.code} {...props} card={card} place={`${team}-4-${index}`} />
            )}
            {!card && locked.has(`4-${index}`) && <LockedMark />}
            {pick(`4-${index}`)}
            {linkBadge(`4-${index}`)}
          </li>
        ))}
      </ol>
      <ol className="zones spell-row" aria-label={`Magias e armadilhas de ${name}`}>
        {side.spells.map((card, index) => (
          <li
            key={index}
            className="zone"
            data-place={`${team}-8-${index}`}
            data-scale={(props.view.pendulum && (index === 0 || index === 4)) || undefined}
            data-fresh={props.freshPlace === `${team}-8-${index}` || undefined}
            data-actionable={lit(`8-${index}`)}
            data-target={aimed(`8-${index}`)}
            data-free={free(`8-${index}`)}
            data-suggested={suggested(`8-${index}`)}
          >
            {card && (
              <CardView key={card.code} {...props} card={card} place={`${team}-8-${index}`} />
            )}
            {!card && locked.has(`8-${index}`) && <LockedMark />}
            {pick(`8-${index}`)}
            {linkBadge(`8-${index}`)}
          </li>
        ))}
      </ol>
      <PileButton
        {...props}
        className="pile-grave"
        place={`${team}-16`}
        lit={lit("16")}
        aimed={aimed("16")}
        label={label("Cemitério", "Seu cemitério")}
        pile={side.grave}
        onOpen={open(GRAVE)}
      />
      <div
        className={side.deck <= LOW_DECK ? "zone pile pile-deck low" : "zone pile pile-deck"}
        role="group"
        data-actionable={lit("1")}
        aria-label={`${label("Deck", "Seu deck")}, ${count(side.deck)}${deckTop(props, side.deck_top)}`}
      >
        {side.deck_top ? (
          <TopCard {...props} code={side.deck_top} />
        ) : (
          side.deck > 0 && <span className="card back" aria-hidden="true" />
        )}
        <span className="pile-count" aria-hidden="true">
          {side.deck}
        </span>
      </div>
      {side.extra_cards ? (
        <PileButton
          {...props}
          className="pile-extra"
          lit={lit("64")}
          label="Seu Extra"
          pile={side.extra_cards}
          hideTop
          onOpen={open(EXTRA)}
        />
      ) : side.extra_up ? (
        <button
          type="button"
          className="zone pile pile-extra"
          data-actionable={lit("64")}
          aria-label={`Extra de ${name}, ${count(side.extra)}, ${side.extra_up.length} com a face para cima`}
          onClick={open(EXTRA)}
        >
          <TopCard {...props} code={side.extra_up.at(-1)?.code ?? 0} />
          <span className="pile-count" aria-hidden="true">
            {side.extra}
          </span>
        </button>
      ) : (
        <div
          className="zone pile pile-extra"
          role="group"
          aria-label={`${label("Extra", "Seu Extra")}, ${count(side.extra)}`}
        >
          {side.extra > 0 && <span className="card back" aria-hidden="true" />}
          <span className="pile-count" aria-hidden="true">
            {side.extra}
          </span>
        </div>
      )}
    </div>
  );
  const handKeys = cardKeys(side.hand);
  const hand = (
    <ol
      className="hand"
      aria-label={props.opponent ? `Mão de ${name}` : "Sua mão"}
      style={{ "--count": side.hand.length } as CSSProperties}
    >
      {side.hand.map((card, index) => (
        <li key={handKeys[index]} data-actionable={lit(`2-${index}`)}>
          <CardView {...props} card={card} place={`${team}-2-${index}`} />
        </li>
      ))}
    </ol>
  );
  const info = (
    <div className="side-info">
      <span className="side-player">
        <Portrait name={name} avatar={props.portraits?.get(team)} />
        {side.notes && <SideNotes team={team} name={name} notes={side.notes} />}
      </span>
      <strong>{name}</strong>
      {props.emotes?.has(team) && (
        <span className="emote" role="status">
          {props.emotes.get(team)}
        </span>
      )}
      <span className="lp" data-lp={team}>
        <span className="lp-label">PV</span> {side.lp}
        <LpChange event={props.lpChanges?.get(team)} />
      </span>
      <svg className="lp-gauge" viewBox="0 0 100 4" preserveAspectRatio="none" aria-hidden="true">
        <rect width={lpPercent(side.lp)} height="4" />
      </svg>
      <button
        type="button"
        className="pile-banished"
        data-actionable={lit("32")}
        data-target={aimed("32")}
        onClick={open(BANISHED)}
      >
        Banidas {side.banished.length}
        {hint("32")}
      </button>
      <span className="side-piles">
        <span className="side-counts">
          <span className={side.deck <= LOW_DECK ? "side-deck low" : "side-deck"}>
            Deck {side.deck}
          </span>
          {side.extra_cards ? (
            <button
              type="button"
              className="side-extra"
              data-actionable={lit("64")}
              onClick={open(EXTRA)}
            >
              Extra {side.extra_cards.length}
              {hint("64")}
            </button>
          ) : side.extra_up ? (
            <button
              type="button"
              className="side-extra"
              data-actionable={lit("64")}
              onClick={open(EXTRA)}
            >
              Extra {side.extra} ({side.extra_up.length} à vista)
              {hint("64")}
            </button>
          ) : (
            <span>Extra {side.extra}</span>
          )}
        </span>
        <button
          type="button"
          className="side-pile side-grave"
          data-actionable={graveLit}
          data-target={aimed("16")}
          aria-label={`${label("Cemitério", "Seu cemitério")}, ${count(side.grave.length)}${graveLit ? usable : ""}`}
          onClick={open(GRAVE)}
        >
          {graveLit && <LitMark />}
          {side.grave.at(-1)?.code ? (
            <TopCard {...props} code={side.grave.at(-1)?.code ?? 0} />
          ) : (
            <span className="card empty" aria-hidden="true" />
          )}
          <span aria-hidden="true">{side.grave.length}</span>
        </button>
        {side.deck_top && (
          <span
            className="side-pile side-deck-top"
            role="img"
            aria-label={`${label("Deck", "Seu deck")}${deckTop(props, side.deck_top)}`}
          >
            <TopCard {...props} code={side.deck_top} />
          </span>
        )}
        {side.field_spell?.code && (
          <button
            type="button"
            className="side-pile side-field"
            aria-label={`Magia de campo de ${name}`}
            data-target={aimed("8-5")}
            onClick={() => props.onCard(side.field_spell?.code ?? 0)}
          >
            <TopCard {...props} code={side.field_spell.code} />
          </button>
        )}
      </span>
    </div>
  );
  return (
    <section
      className={`${props.opponent ? "side opponent" : "side"} ${look.className}`}
      style={look.style}
      aria-label={`Lado de ${name}`}
    >
      {props.opponent ? (
        <>
          {info}
          {hand}
          {field}
        </>
      ) : (
        <>
          {field}
          {hand}
          {info}
        </>
      )}
    </section>
  );
}

const LOW_DECK = 5;

const usableHint = (props: Props) => `, tem carta para ${pickVerb(props.view.prompt)}`;

const count = (total: number) => (total === 1 ? "1 carta" : `${total} cartas`);

function PileButton(
  props: Props & {
    className: string;
    label: string;
    pile: HandCard[];
    hideTop?: boolean;
    place?: string;
    lit?: boolean;
    aimed?: boolean;
    onOpen: () => void;
  },
) {
  const top = props.hideTop ? undefined : props.pile.at(-1)?.code;
  return (
    <button
      type="button"
      className={`zone pile ${props.className}`}
      data-place={props.place}
      data-actionable={props.lit}
      data-target={props.aimed}
      aria-label={`${props.label}, ${count(props.pile.length)}${props.lit ? usableHint(props) : ""}`}
      onClick={props.onOpen}
    >
      {props.lit && <LitMark />}
      {top ? (
        <TopCard {...props} code={top} />
      ) : (
        props.pile.length > 0 && <span className="card back" aria-hidden="true" />
      )}
      <span className="pile-count" aria-hidden="true">
        {props.pile.length}
      </span>
    </button>
  );
}

function deckTop(props: Props, code: number | undefined) {
  if (!code) return "";
  const card = props.cards.get(code);
  return `, virado com a face para cima: ${card ? displayName(card, props.language) : `carta ${code}`} no topo`;
}

function TopCard(props: Props & { code: number }) {
  return (
    <span className="card" aria-hidden="true">
      <CardImage card={props.cards.get(props.code)} size="p" width={56} height={82} />
    </span>
  );
}

const LP_SIGNS: Record<string, string> = { damage: "−", cost: "−", recover: "+" };

function LpChange({ event }: { event?: DuelEvent }) {
  if (!event) return null;
  const kind = String(event.kind);
  return (
    <span key={event.id} className={`lp-change ${kind}`} aria-hidden="true">
      {LP_SIGNS[kind] ?? ""}
      {Number(event.amount).toLocaleString("pt-BR")}
    </span>
  );
}

function ZoneButton(props: Props & { place: string }) {
  const zone = props.zones?.free.get(props.place);
  if (!zone || !props.onZone) return null;
  const suggested = props.zones?.suggested === props.place;
  return (
    <button
      type="button"
      className="zone-pick"
      aria-label={suggested ? `${zone.label} (sugerida)` : zone.label}
      onClick={() => props.onZone?.(props.place)}
    />
  );
}

function ChainBadge({ links }: { links?: number[] }) {
  if (!links) return null;
  return (
    <span className="chain-badge">
      <span className="visually-hidden">{links.length === 1 ? "Elo " : "Elos "}</span>
      {links.join(" e ")}
    </span>
  );
}
