import type { LinkMaterials } from "./linkSummon.ts";

type Step = { label: string; run: () => void; disabled?: boolean };

export type TableTask = {
  heading: string;
  line: string;
  main: Step;
  back?: Step;
};

export function materialsTask(options: {
  materials: LinkMaterials;
  name?: string;
  picked: string[];
  nameOf: (code: number) => string;
  onIndex: (index: number) => void;
}): TableTask {
  const { materials, onIndex } = options;
  const last = options.picked.findLast((place) => materials.chosen.includes(place));
  const undo = last ?? materials.chosen.at(-1);
  const index = undo === undefined ? undefined : materials.places.get(undo);
  return {
    heading: materials.heading,
    line: options.name ? `${materials.line} para trazer ${options.name}.` : `${materials.line}.`,
    main: { label: "Invocar", run: () => onIndex(-1), disabled: !materials.ready },
    back:
      undo !== undefined && index !== undefined
        ? {
            label: `Tirar ${options.nameOf(materials.codes[index] ?? 0)}`,
            run: () => onIndex(index),
          }
        : {
            label: "Cancelar a invocação",
            run: () => onIndex(-1),
            disabled: !materials.cancelable,
          },
  };
}

export const zoneTask = (name: string, run: () => void): TableTask => ({
  heading: "Escolha a zona",
  line: `Toque em outra zona para mudar o lugar de ${name}.`,
  main: { label: "Pôr aqui", run },
});
