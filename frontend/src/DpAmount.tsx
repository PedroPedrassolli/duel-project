import { formatNumber, signedDp } from "./format.ts";
import { useDpChange } from "./useDpChange.ts";

export function DpAmount(props: { value: number; from?: number; className?: string }) {
  const [change, clear] = useDpChange(props.value, props.from);
  return (
    <span className={props.className ? `dp-amount ${props.className}` : "dp-amount"}>
      {formatNumber(props.value)} DP
      {change && (
        <span
          key={change.id}
          className={change.amount > 0 ? "dp-change gain" : "dp-change spend"}
          aria-hidden="true"
          onAnimationEnd={(event) => {
            if (event.target === event.currentTarget) clear();
          }}
        >
          <svg className="coin" viewBox="0 0 16 16">
            <circle cx="8" cy="8" r="7" />
            <circle cx="8" cy="8" r="4.5" fill="none" />
          </svg>
          {signedDp(change.amount)}
        </span>
      )}
    </span>
  );
}
