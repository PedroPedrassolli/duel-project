import type { CSSProperties } from "react";
import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import type { DuelEvent, HandCard, Side } from "./api.ts";
import { chainLinksByPlace, targetPlaces } from "./actionable.ts";
import type { Pile, Props } from "./boardTypes.ts";
import { CardView } from "./CardView.tsx";
import { Portrait } from "./Portrait.tsx";
import { lpPercent } from "./lpGauge.ts";
import { sleeveLook } from "../sleeve.ts";
import { SideNotes } from "./SideNotes.tsx";

export function SideArea(
  props: Props & { side: Side; opponent?: boolean; onPile: (pile: Pile) => void },
) {
  const { side } = props;
  const name = props.names[side.team] ?? "Duelista";
  const look = sleeveLook(props.sleeves?.[side.team]);
  const team = side.team;
  const label = (pile: string, own: string) => (props.opponent ? `${pile} de ${name}` : own);
  const lit = (place: string) => props.actionable?.has(`${team}-${place}`) || undefined;
  const targets = targetPlaces(props.chain);
  const aimed = (place: string) => targets.has(`${team}-${place}`) || undefined;
  const free = (place: string) => props.zones?.free.has(`${team}-${place}`) || undefined;
  const suggested = (place: string) => props.zones?.suggested === `${team}-${place}` || undefined;
  const pick = (place: string) => <ZoneButton {...props} place={`${team}-${place}`} />;
  const links = chainLinksByPlace(props.chain);
  const linkBadge = (place: string) => <ChainBadge links={links.get(`${team}-${place}`)} />;
  const open = (title: string, cards: HandCard[], location: number) => () =>
    props.onPile({
      title,
      cards: cards
        .map((card, index) => ({ card, place: `${team}-${location}-${index}` }))
        .reverse(),
    });
  const openExtraUp = open(`Extra à vista de ${name}`, side.extra_up ?? [], 64);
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
        {side.field_spell && <CardView {...props} card={side.field_spell} place={`${team}-8-5`} />}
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
            {card && <CardView {...props} card={card} place={`${team}-4-${index}`} />}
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
            {card && <CardView {...props} card={card} place={`${team}-8-${index}`} />}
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
        onOpen={open(label("Cemitério", "Seu cemitério"), side.grave, 16)}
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
          onOpen={open("Seu Extra", side.extra_cards, 64)}
        />
      ) : side.extra_up ? (
        <button
          type="button"
          className="zone pile pile-extra"
          aria-label={`Extra de ${name}, ${count(side.extra)}, ${side.extra_up.length} com a face para cima`}
          onClick={openExtraUp}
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
  const hand = (
    <ol
      className="hand"
      aria-label={props.opponent ? `Mão de ${name}` : "Sua mão"}
      style={{ "--count": side.hand.length } as CSSProperties}
    >
      {side.hand.map((card, index) => (
        <li key={index} data-actionable={lit(`2-${index}`)}>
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
        onClick={open(label("Cartas banidas", "Suas cartas banidas"), side.banished, 32)}
      >
        Banidas {side.banished.length}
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
              onClick={open("Seu Extra", side.extra_cards, 64)}
            >
              Extra {side.extra_cards.length}
            </button>
          ) : side.extra_up ? (
            <button type="button" className="side-extra" onClick={openExtraUp}>
              Extra {side.extra} ({side.extra_up.length} à vista)
            </button>
          ) : (
            <span>Extra {side.extra}</span>
          )}
        </span>
        <button
          type="button"
          className="side-pile side-grave"
          data-actionable={lit("16")}
          data-target={aimed("16")}
          aria-label={`${label("Cemitério", "Seu cemitério")}, ${count(side.grave.length)}`}
          onClick={open(label("Cemitério", "Seu cemitério"), side.grave, 16)}
        >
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
      aria-label={`${props.label}, ${count(props.pile.length)}`}
      onClick={props.onOpen}
    >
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
