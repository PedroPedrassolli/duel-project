import type { PointedMark } from "./linkArrows.ts";

export function PointedMarks({ marks }: { marks: PointedMark[] | undefined }) {
  return marks?.map(({ right, up, mine }) => (
    <span
      key={`${right} ${up} ${mine}`}
      className={mine ? "pointed-mark" : "pointed-mark theirs"}
      data-side={`${up > 0 ? "top" : up < 0 ? "bottom" : "middle"} ${right > 0 ? "right" : right < 0 ? "left" : "center"}`}
      aria-hidden="true"
    />
  ));
}
