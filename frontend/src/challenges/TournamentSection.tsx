import { useState } from "react";
import { EraTabs } from "../eras/EraTabs.tsx";
import type { EraId } from "../eras/eras.ts";
import { MissionSection } from "./MissionSection.tsx";
import { doneByEra, eraInProgress, type Tournament } from "./tournaments.ts";

export function TournamentSection({ tournaments }: { tournaments: Tournament[] }) {
  const [chosen, setChosen] = useState<EraId | "">("");
  const era = chosen || eraInProgress(tournaments);
  return (
    <MissionSection
      id="tournaments-title"
      title="Campeonatos"
      missions={tournaments.filter((tournament) => tournament.era === era)}
      hint="Vale a vitória contra um personagem da época ou, entre jogadores, com um deck dela."
    >
      <EraTabs value={era} notes={doneByEra(tournaments)} onChange={setChosen} />
    </MissionSection>
  );
}
